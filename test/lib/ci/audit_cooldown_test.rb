# frozen_string_literal: true

require 'test_helper'
require 'bundler/audit/advisory'

class Ci::AuditCooldownTest < ActiveSupport::TestCase
  NOW = Time.utc(2026, 12, 27, 12)
  Release = Data.define(:version, :created_at, :required_ruby_version, :remote)
  Remote = Data.define(:effective_cooldown)
  LockedGem = Data.define(:name, :version)

  test '修正版がすべて期間中なら、最初に取り込める版と日時を返す' do
    fix = pending_fix(release('1.0.1', days_ago: 2), release('1.0.2', days_ago: 1))

    assert_equal Gem::Version.new('1.0.1'), fix[:version]
    assert_equal NOW + 5.days, fix[:available_at]
  end

  test '期間が明けた修正版が 1 つでもあれば保留にしない' do
    assert_nil pending_fix(release('1.0.1', days_ago: 7), release('1.0.2', days_ago: 1))
  end

  test '修正版が無ければ保留にしない' do
    assert_nil pending_fix
    assert_nil pending_fix(release('1.0.0', days_ago: 1))
    assert_nil pending_fix(release('1.0.1.rc1', days_ago: 1), patched: '>= 1.0.1.rc1')
  end

  test '脆弱なままの新しい版は、期間が明けていても修正版とみなさない' do
    fix = pending_fix(release('1.0.1', days_ago: 30), release('1.0.2', days_ago: 1), patched: '>= 1.0.2')

    assert_equal Gem::Version.new('1.0.2'), fix[:version]
  end

  test '今の Ruby で使えない版は修正版とみなさない' do
    assert_nil pending_fix(release('1.0.1', days_ago: 1, ruby: '>= 99'))
  end

  test '公開日時が無い版と、cooldown が無い・0 の source は保留にしない' do
    assert_nil pending_fix(release('1.0.1', days_ago: nil))
    assert_nil pending_fix(release('1.0.1', days_ago: 1, cooldown: nil))
    assert_nil pending_fix(release('1.0.1', days_ago: 1, cooldown: 0))
  end

  test 'プラットフォーム別の gem が 1 つでも期間中なら、その版は期間中とみなす' do
    fix = pending_fix(release('1.0.1', days_ago: 8), release('1.0.1', days_ago: 6))

    assert_equal NOW + 1.day, fix[:available_at]
  end

  private
    def pending_fix(*releases, patched: '>= 1.0.1')
      advisory = Bundler::Audit::Advisory.new(
        unaffected_versions: [], patched_versions: [ Gem::Requirement.new(patched) ]
      )
      gem = LockedGem.new(name: 'example', version: Gem::Version.new('1.0.0'))

      Ci::AuditCooldown.new(releases_for: ->(_gem) { releases }, now: NOW).pending_fix(gem, advisory)
    end

    def release(version, days_ago:, ruby: '>= 0', cooldown: 7)
      Release.new(
        version: Gem::Version.new(version),
        created_at: days_ago && NOW - days_ago.days,
        required_ruby_version: Gem::Requirement.new(ruby),
        remote: Remote.new(effective_cooldown: cooldown)
      )
    end
end
