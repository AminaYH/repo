# frozen_string_literal: true

class AddVariableTypeToFeatureVariables < ActiveRecord::Migration[6.0]
  def change
    add_column :feature_variables, :variable_type, :string, null: false, default: "number"
  end
end
