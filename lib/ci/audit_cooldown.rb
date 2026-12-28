# frozen_string_literal: true

require 'bundler'

module Ci
  # bundler-audit の指摘のうち、修正版がまだ Bundler の cooldown 期間中のものを見分ける。
  #
  # 修正版の公開と脆弱性情報の登録はほぼ同時なので、Gemfile の cooldown が明けるまでは
  # `bundle update` しても修正版を取り込めず、監査だけが失敗し続ける。
  # 保留にするのは「修正版があり、そのすべてが cooldown 期間中」のときだけ。修正版が無い、
  # cooldown 明けの修正版が 1 つでもある、公開日時を確かめられない場合は保留にしない（監査は失敗する）。
  class AuditCooldown
    SECONDS_PER_DAY = 86_400

    # releases_for: gem（lockfile の spec）を受け取り、公開済みの版（version / created_at /
    # required_ruby_version / remote を持つ spec）の配列を返すもの
    def initialize(releases_for: BundlerReleases.new, now: Time.now)
      @releases_for = releases_for
      @now = now
      @releases = {}
    end

    # 最初に取り込めるようになる修正版と、その日時。保留にしないときは nil
    def pending_fix(gem, advisory)
      fixes = releases(gem).select { |release| fix?(release, gem, advisory) }.group_by(&:version)
      return if fixes.empty?

      # プラットフォーム別の gem は、1 つでも期間中なら Bundler がその版ごと除外する
      available = fixes.transform_values { |specs| specs.map { |spec| available_at(spec) }.max }
      return if available.values.any? { |time| time <= @now }

      version, time = available.min_by { |fix_version, fix_time| [ fix_time, fix_version ] }
      { version: version, available_at: time }
    end

    private
      def releases(gem)
        @releases[gem.name] ||= @releases_for.call(gem)
      end

      def fix?(release, gem, advisory)
        release.version > gem.version &&
          !release.version.prerelease? &&
          release.required_ruby_version.satisfied_by?(Gem.ruby_version) &&
          !advisory.vulnerable?(release.version)
      end

      # 公開日時が無い版は、Bundler と同じく cooldown の対象外（すぐ取り込める）とみなす
      def available_at(release)
        days = release.remote&.effective_cooldown
        return Time.at(0) if release.created_at.nil? || days.nil?

        release.created_at + (days * SECONDS_PER_DAY)
      end

      # Gemfile の source（cooldown を含む）から公開済みの版を取得する。
      # cooldown の日数は Bundler 自身に決めさせる（BUNDLE_COOLDOWN などの設定が Gemfile より優先）
      class BundlerReleases
        def call(gem)
          return [] unless gem.source.is_a?(Bundler::Source::Rubygems)

          Bundler.ui.silence do
            sources.flat_map do |source|
              source.remotes.flat_map { |uri| fetch(gem, source, uri) }
            end
          end
        rescue Bundler::BundlerError => error
          warn "bundler-audit: #{gem.name} の公開日時を取得できませんでした（#{error.class}: #{error.message}）"
          []
        end

        private
          def sources
            @sources ||= Bundler::Definition
              .build(Bundler.default_gemfile, Bundler.default_lockfile, nil)
              .sources.rubygems_sources
          end

          def fetch(gem, source, uri)
            remote = Bundler::Source::Rubygems::Remote.new(uri, cooldown: source.cooldown_for(uri))
            Bundler::Fetcher.new(remote).specs_with_retry([ gem.name ], source).search(gem.name)
          end
      end
      private_constant :BundlerReleases
  end
end
