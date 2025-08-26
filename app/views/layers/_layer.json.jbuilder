# frozen_string_literal: true

json.extract! layer,
              :id,
              :name,
              :projection,
              :locale,
              :format,
              :version,
              :tiled,
              :z_index,
              :is_visible_by_default,
              :layers,
              :attributions,
              :opacity_by_default,
              :layer_source_id,
              :layer_type_id,
              :is_imported,
              :workspace,
              :sql_table,
              :feature_type,
              :ready?,
              :group_options,
              :feature_variable_ids,
              :dependent_layer_ids,
              :feature_dependency_config_ids,
              :feature_dependent_config_ids,
              :feature_attribute_names,
              :source_url,
              :paint,
              :geometry_type,
              :organisation_id,
              :original_layer_id,
              :parent_filter,
              :label_format,
              :groupped_in,
              :zoom_level

json.paint JSON.dump(layer.paint)

if layer.shapefile.attached?
  begin
    json.attributes_schema layer.feature_class.attribute_details
  rescue StandardError => error
    json.attributes_schema Hash.new
    json.import_error error.message
  end
  json.feature_class_name layer.feature_class_name
  json.feature_collection_name layer.feature_collection_name
  json.filename layer.filename
  json.shapefile layer.shapefile.blob
  json.shapefile_url rails_blob_url(layer.shapefile)
  json.is_resource layer.is_resource
end

json.icon "/layers/#{layer.id}/icon.svg"
# begin
#   json.icon_svg_content layer.icon.download if layer.icon.attached?
# rescue StandardError
#   nil
# end

json.url layer_url(layer, format: :json)

json.organisation_id layer.organisation_id if current_user.superadmin?

json.is_child_layer layer.layer_source.is_child_default
# json.group_options layer.group_options[0] if layer.layer_source.is_child_default
