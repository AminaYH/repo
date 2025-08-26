# frozen_string_literal: true

class ExtractRulesFromLayerStyles < ActiveRecord::Migration[7.0]
  def get_attachable_icon layer_style, icon_name # rubocop:disable Metrics/MethodLength
    return if icon_name.blank?

    icon = layer_style.icons.find { |icon_data| icon_data.symbolize_keys[:name] == icon_name }
    return if icon.blank?

    icon.symbolize_keys!

    basename = icon_name.gsub(/\.svg$/, "")
    filepath = "/tmp/#{basename}.svg"
    File.write filepath, icon[:content]

    ActiveStorage::Blob.create_and_upload!(
      io: File.open(filepath),
      filename: "#{basename}.svg",
      content_type: "image/svg+xml"
    )
  end

  def up # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
    LayerStyle.all.find_each do |layer_style|
      next if layer_style.attributes["rules"].blank?

      rules_attributes = layer_style.attributes["rules"].map do |rule|
        attached_icon = get_attachable_icon layer_style, rule["icon"]
        style = rule["color"] || {}

        if rule["filters"].present?
          rule["filters"].each do |filter|
            style = style.merge(filter["color"]) if filter["color"].present?
          end
        end

        {
          name: rule["name"],
          style:,
          filters: rule["filters"],
          symbolizer_args: rule["symbolizer_args"],
          icon_name: attached_icon ? nil : rule["icon"],
          time_field: rule["timeField"],
          icon: attached_icon
        }
      end
      layer_style.update! rules_attributes:
    end
  rescue ::Layer::NotFoundOnGeoserver
    Rails.logger.error "Layer #{Enedis::Layers::POSTES_SOURCES} not found on geoserver"
  end

  def down
    # LayerStyle.joins(:rules).distinct.each do |layer_style|
    #   layer_style.update!(
    #     rules: layer_style.rules.map do |attributes|
    #              attributes["color"] = attributes["style"].delete if attributes["style"].present?
    #              attributes
    #            end
    #   )
    # end

    LayerStyleRule.delete_all
  end
end
