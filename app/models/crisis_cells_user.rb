# == Schema Information
#
# Table name: crisis_cells_users
#
#  crisis_cell_id :bigint           not null
#  user_id        :bigint           not null
#
# Indexes
#
#  index_crisis_cells_users_on_crisis_cell_id_and_user_id  (crisis_cell_id,user_id)
#  index_crisis_cells_users_on_user_id_and_crisis_cell_id  (user_id,crisis_cell_id)
#
class CrisisCellsUser < ApplicationRecord
  belongs_to :user
  belongs_to :crisis_cell

  validate :belong_to_same_organisation

  private

  def belong_to_same_organisation
    return if user.organisation == crisis_cell.organisation

    throw ArgumentError
  end
end
