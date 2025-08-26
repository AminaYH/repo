# frozen_string_literal: true

class ReplaceFeatureAttributeByFeatureVariableInRequirements < ActiveRecord::Migration[6.0]
  def change
    remove_column :requirements, :dependency_attribute, :string, null: false, default: ""
    add_reference :requirements, :dependency_variable, index: true, foreign_key: {to_table: :feature_variables}
  end
end
