# frozen_string_literal: true

class CreateActions < ActiveRecord::Migration[7.1]
  def change
    create_table :actions do |t|
      t.references :action_plan, null: false, foreign_key: true
      t.string :title
      t.jsonb :specifications

      t.timestamps
    end
  end
end
