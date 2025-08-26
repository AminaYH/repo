# frozen_string_literal: true

require "rdiscount"

# @see https://stackoverflow.com/questions/4163560/how-can-i-automatically-render-partials-using-markdown-in-rails-3/10131299#10131299
# @description This class is used to render markdown files in the views.
module MarkdownHandler
  def self.erb
    @erb ||= ActionView::Template.registered_template_handler :erb
  end

  def self.call template, source
    compiled_source = erb.call template, source
    "RDiscount.new(begin;#{compiled_source}.to_s;end).to_html"
  end
end

ActionView::Template.register_template_handler :md, MarkdownHandler
