# frozen_string_literal: true

class CreateValueModificator < ActiveRecord::Migration[6.0]
  def change
    create_table :value_modificators do |t|
      t.references :action_plan_effect, null: false, foreign_key: true
      t.string :modificator_type
      t.integer :add_value
      t.string :replace_by_value

      t.timestamps
    end
  end
end
