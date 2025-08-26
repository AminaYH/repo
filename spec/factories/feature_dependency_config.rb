# frozen_string_literal: true

# == Schema Information
#
# Table name: layers
#
#  id                    :bigint           not null, primary key
#  attributions          :text
#  feature_class_name    :string
#  feature_type          :string
#  filename              :string
#  format                :string           default("image/png")
#  is_imported           :boolean          default(FALSE)
#  is_visible_by_default :boolean          default(TRUE)
#  layers                :text
#  locale                :string           default("LATIN1")
#  name                  :string
#  opacity_by_default    :float            default(1.0)
#  projection            :string
#  schema                :string
#  sql_table             :string
#  sql_view              :text
#  tiled                 :boolean          default(TRUE)
#  url                   :string
#  version               :string           default("1.1.1")
#  workspace             :string
#  z_index               :integer          default(1)
#  layer_source_id       :bigint
#  layer_type_id         :bigint
#
# Indexes
#
#  index_layers_on_layer_source_id  (layer_source_id)
#  index_layers_on_layer_type_id    (layer_type_id)
#

FactoryBot.define do
  factory :feature_dependency_config, class: "FeatureDependencyConfig" do
    layer { create :layer }
    dependency { create :layer }
    feature_attribute { "name" }
    dependency_attribute { "name" }

    ignore_graph_db { true }
  end
end
