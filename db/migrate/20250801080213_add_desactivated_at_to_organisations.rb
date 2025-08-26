class AddDesactivatedAtToOrganisations < ActiveRecord::Migration[7.2]
  def change
    add_column :organisations, :desactivated_at, :datetime
  end
end
