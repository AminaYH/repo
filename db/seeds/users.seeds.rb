# frozen_string_literal: true

unless Rails.env.test?
  return if User.any? # Seed already planted

  ## Cannot create it in migrations, it fails somewhy because of default_scope
  keyros_role = Role.find_or_create_by name: Role::SUPERADMIN

  ## Create super secret admin user
  keyros = User.create!(
    email: ENV.fetch("SUPERADMIN_EMAIL"),
    username: ENV.fetch("SUPERADMIN_USERNAME"),
    password: Rails.application.credentials.dig(:superadmin, :password),
    password_confirmation: Rails.application.credentials.dig(:superadmin, :password),
    confirmed_at: Time.zone.now,
    organisation: Organisation.public_org
  )
  keyros.add_role :admin
  keyros.add_role :user
  keyros.roles << keyros_role
  keyros.save!

  ## Create admin user
  admin = User.create!(
    email: ENV.fetch("ADMIN_EMAIL"),
    username: ENV.fetch("ADMIN_EMAIL"),
    password: ENV.fetch("ADMIN_PASSWORD"),
    password_confirmation: ENV.fetch("ADMIN_PASSWORD"),
    confirmed_at: Time.zone.now,
    organisation: Organisation.public_org
  )
  admin.add_role :admin
  admin.add_role :user
  admin.save!
end
