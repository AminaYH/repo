class AddAllowApiUsersToOrganisation < ActiveRecord::Migration[7.2]
  def change
    add_column :organisations, :allow_api_users, :boolean, default: false
  end
end
