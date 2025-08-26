class AddNewRoles < ActiveRecord::Migration[7.2]
  def up
    add_index :roles, :name, unique: true
    add_column :roles, :precedence, :integer
    Role.reset_column_information
    Role.find_or_create_by!(name: Role::SUPERADMIN).update(precedence: 0)
    Role.find_or_create_by! name: Role::OWNER, precedence: 10
    Role.find_or_create_by!(name: Role::ADMIN).update(precedence: 20)
    Role.find_or_create_by! name: Role::EDITOR, precedence: 30
    Role.find_or_create_by! name: Role::OPERATOR, precedence: 50
    Role.find_or_create_by! name: Role::COMMENTATOR, precedence: 70
    Role.find_or_create_by!(name: Role::USER).update(precedence: 90)
  end

  def down
    Role.where(name: Role::OWNER).destroy_all
    Role.where(name: Role::COMMENTATOR).destroy_all
    Role.where(name: Role::OPERATOR).destroy_all
    Role.where(name: Role::EDITOR).destroy_all
    remove_column :roles, :is_profile_role
    remove_index :roles, :name
  end
end
