# frozen_string_literal: true

class CreateFeatureConfigurationActionPlans < ActiveRecord::Migration[7.1]
  def change
    create_table :feature_configuration_action_plans do |t|
      t.references :action_plan, null: false, foreign_key: true
      t.references :feature_configuration, null: false, foreign_key: true

      t.timestamps
    end
  end
end
