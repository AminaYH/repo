# frozen_string_literal: true

class CreateFeatureConfigurationContact < ActiveRecord::Migration[7.1]
  def change
    create_table :feature_configuration_contacts do |t|
      t.references :contact, null: false, foreign_key: true
      t.references :feature_configuration, null: false, foreign_key: true

      t.timestamps
    end
  end
end
