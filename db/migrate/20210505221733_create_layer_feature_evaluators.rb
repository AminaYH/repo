# frozen_string_literal: true

class CreateLayerFeatureEvaluators < ActiveRecord::Migration[6.0]
  def change
    enable_extension "uuid-ossp"
    enable_extension "pgcrypto"
    create_table :layer_feature_evaluators do |t|
      t.string :type, null: false
      t.references :feature_variable, null: false, foreign_key: true
      t.uuid :uuid, null: false, default: "uuid_generate_v4()"
      t.timestamps
    end
  end
end
