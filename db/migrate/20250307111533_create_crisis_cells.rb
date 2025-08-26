# frozen_string_literal: true

class CreateCrisisCells < ActiveRecord::Migration[7.2]
  def up
    create_table :crisis_cells do |t|
      t.string :name
      t.string :color
      t.references :organisation, null: false, foreign_key: true
      t.belongs_to :report_to, foreign_key: {to_table: :crisis_cells}

      t.timestamps
    end
  end

  def down
    drop_table :crisis_cells
  end
end
