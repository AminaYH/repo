# frozen_string_literal: true

# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: 'Star Wars' }, { name: 'Lord of the Rings' }])
#   Character.create(name: 'Luke', movie: movies.first)
#
# Base seeds moved to DB migrations :
#   app/db/migrate/20211118143640_create_admin.rb
# 	app/db/migrate/20211118143641_setup_geoserver.rb
# 	app/db/migrate/20211118143649_create_default_layer_types.rb
# 	app/db/migrate/20211118145340_create_base_layer_sources.rb
# 	app/db/migrate/20211127013910_create_base_map.rb
# 	app/db/migrate/20211127013913_create_base_action_plans.rb

return if Rails.env.test? || Geoserver.any? || ENV.fetch("DISABLE_GEOSERVER", false)

Geoserver.create!(
  name: "Projections",
  url: "http://geoserver:8080",
  workspace: "topp",
  postgis_datastore: "postgis_datastore",
  env_user: "GEOSERVER_ADMIN_USER",
  env_password: "GEOSERVER_ADMIN_PASSWORD"
)

begin
  @tries ||= 0
  GeoserverService.setup!
rescue StandardError => error
  Rails.logger.error "GeoserverService.setup! failed: #{error.message}"
  Rails.logger.error "Retrying in #{@tries} seconds (try #{@tries} of 10)"
  @tries += 1
  sleep @tries
  retry if @tries < 10
end
