# frozen_string_literal: true

class AddUniqueConstraintToFeatureConfiguration < ActiveRecord::Migration[7.1]
  def up
    add_index :feature_configurations, %i[feature_type feature_id], unique: true, name: "by_feature"
  end

  def down
    remove_index :feature_configurations, name: "by_feature"
  end
end
