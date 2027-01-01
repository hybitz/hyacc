# frozen_string_literal: true

require 'will_paginate/view_helpers/action_view'

# will_paginate の出力を Bootstrap 5 の Pagination マークアップにする。
class BootstrapPaginationRenderer < WillPaginate::ActionView::LinkRenderer
  protected

  def html_container(html)
    nav_attrs = container_attributes.except(:class).merge(class: 'pagination-nav')
    tag(:nav, tag(:ul, html, class: 'pagination'), nav_attrs)
  end

  def page_number(page)
    aria_label = @template.will_paginate_translate(:page_aria_label, page: page.to_i) { "Page #{page}" }
    if page == current_page
      tag(:li,
        tag(:span, page, class: 'page-link', 'aria-label': aria_label),
        class: 'page-item active',
        'aria-current': 'page')
    else
      tag(:li,
        link(page, page, class: 'page-link', rel: rel_value(page), 'aria-label': aria_label),
        class: 'page-item')
    end
  end

  def gap
    text = @template.will_paginate_translate(:page_gap) { '&hellip;' }
    tag(:li, tag(:span, text, class: 'page-link'), class: 'page-item disabled')
  end

  def previous_or_next_page(page, text, classname, aria_label = nil)
    if page
      tag(:li,
        link(text, page, class: "page-link #{classname}", 'aria-label': aria_label),
        class: 'page-item')
    else
      tag(:li,
        tag(:span, text, class: 'page-link', 'aria-label': aria_label),
        class: 'page-item disabled')
    end
  end
end
