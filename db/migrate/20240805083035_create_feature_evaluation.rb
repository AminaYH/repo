# frozen_string_literal: true

class CreateFeatureEvaluation < ActiveRecord::Migration[7.1]
  def change
    create_table :feature_evaluations do |t|
      t.json :details

      t.timestamps
    end
    add_belongs_to :feature_evaluations, :feature, polymorphic: true
    add_belongs_to :feature_evaluations, :scenario, foreign_key: {to_table: :layers}
  end
end
