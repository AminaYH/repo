# frozen_string_literal: true

class AddApiOnlyToUsers < ActiveRecord::Migration[6.0]
  def up
    add_column :users,
               :api_only,
               :boolean,
               default: false,
               null: false,
               after: :api_key,
               comment: "If true, the user can only access the API"

    # api_role = Role.find_by name: "api"
    # api_role.users.update_all api_only: true
    # api_role.destroy
  end

  def down
    # Role.create name: "api"
    # User.where(api_only: true).find_each { |user| user.add_role :api }
    remove_column :users, :api_only
  end
end
