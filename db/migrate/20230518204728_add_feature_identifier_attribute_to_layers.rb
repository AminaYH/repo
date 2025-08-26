# frozen_string_literal: true

class AddFeatureIdentifierAttributeToLayers < ActiveRecord::Migration[7.0]
  def change
    add_column :layers,
               :feature_identifier_attribute,
               :string,
               null: true,
               default: nil,
               comment: "The name of the attribute that uniquely identifies a feature"
  end
end
