# frozen_string_literal: true

module LayersHelper
  def layer_icon layer, options = {width: "1.5em", height: "1.5em" }
    if layer.icon&.attached?
      file = layer.icon.download
      doc = Nokogiri::HTML::DocumentFragment.parse file
      svg = doc.at_css "svg"

      options.each { |attr, value| svg[attr.to_s] = value }

      doc.to_html.html_safe # ruboco:disable Rails/OutputSafety
    else
      content_tag :i, "", class: "fas fa-map-marker"
    end
  rescue ActiveStorage::FileNotFoundError
    Rails.logger.warn "#{layer.icon.filename} of layer ##{layer.id} not found"
    content_tag :i, "", class: "fas fa-exclamation-triangle text-warning", title: "Icon not found"
  end
end
