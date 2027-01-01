# frozen_string_literal: true

module BootstrapWillPaginateHelper
  def will_paginate(collection = nil, options = {})
    options, collection = collection, nil if collection.is_a?(Hash)
    options = (options || {}).symbolize_keys
    options[:renderer] ||= BootstrapPaginationRenderer
    super(collection, options)
  end
end

ActiveSupport.on_load(:action_view) do
  prepend BootstrapWillPaginateHelper
end
