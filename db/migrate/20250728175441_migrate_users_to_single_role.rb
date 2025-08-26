class MigrateUsersToSingleRole < ActiveRecord::Migration[7.2]
  def up
    add_reference :users, :role, null: true, foreign_key: true

    User.all.each do |user|
      if user.has_role? :keyros
        user.update role: Role.find_by(name: Role::SUPERADMIN)
      elsif user.has_role? :api
        user.update role: Role.find_by(name: Role::API)
      elsif user.has_role? :admin
        user.update role: Role.find_by(name: Role::OWNER)
      else
        user.update role: Role.find_by(name: Role::USER)
      end
    end
    drop_table :users_roles
    change_column_null :users, :role_id, false
  end

  def down
    create_table :users_roles, id: false do |t|
      t.references :user
      t.references :role
    end
    User.all.each { |user| user.add_role user.role }
    remove_reference :users, :role
  end
end
