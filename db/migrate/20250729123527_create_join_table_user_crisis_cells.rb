class CreateJoinTableUserCrisisCells < ActiveRecord::Migration[7.2]
  def change
    create_join_table :users, :crisis_cells do |t|
      t.index %i[user_id crisis_cell_id]
      t.index %i[crisis_cell_id user_id]
    end
  end
end
