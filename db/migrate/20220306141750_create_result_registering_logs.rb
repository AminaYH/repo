# frozen_string_literal: true

class CreateResultRegisteringLogs < ActiveRecord::Migration[6.0]
  def change
    create_table :result_registering_logs do |t|
      t.references :result_registering, null: false, foreign_key: true
      t.references :feature, index: true, polymorphic: true
      t.string :level
      t.string :message
      t.jsonb :details

      t.timestamps
    end
  end
end
