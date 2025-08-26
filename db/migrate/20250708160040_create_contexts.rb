class CreateContexts < ActiveRecord::Migration[7.2]
  def change
    create_table :contexts do |t|
      t.string :title
      t.string :context_type
      t.date :start_date
      t.date :end_date
      t.references :organisation, null: false, foreign_key: true

      t.timestamps
    end
  end
end
