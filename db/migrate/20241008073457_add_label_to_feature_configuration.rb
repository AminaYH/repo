# frozen_string_literal: true

class AddLabelToFeatureConfiguration < ActiveRecord::Migration[7.1]
  def change
    add_column :feature_configurations, :label, :string
  end
end
