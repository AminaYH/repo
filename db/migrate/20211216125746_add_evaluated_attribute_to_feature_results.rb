# frozen_string_literal: true

class AddEvaluatedAttributeToFeatureResults < ActiveRecord::Migration[6.0]
  def change
    add_column :feature_results, :evaluated_attribute, :string, default: nil, null: true
  end
end
