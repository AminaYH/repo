class CreateConversations < ActiveRecord::Migration[7.2]
  def change
    create_table :conversations do |t|
      t.references :context, null: true, foreign_key: true
      t.string :visibility
      t.references :user, null: true, foreign_key: true
      t.references :crisis_cell, null: true, foreign_key: true
      t.references :commentable, polymorphic: true, null: false

      t.timestamps
    end
  end
end
