# frozen_string_literal: true

require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require File.expand_path("../config/environment", __dir__)
abort "The Rails environment is running in production mode!" if Rails.env.production?

require "capybara/rspec"
require "devise"
require "rspec/rails"
require_relative "support/controller_macros"
require_relative "support/encryption_helpers"
require_relative "support/layer_helpers"
require_relative "support/request_helpers"

# Check for pending migrations
begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => error
  Rails.logger.error error.to_s.strip
  exit 1
end

# Capybara configuration
Capybara.register_driver :chrome_headless do |app|
  options = {args: %w[no-sandbox headless disable-gpu window-size=1400,1400]}
  options[:url] = ENV["HUB_URL"] if ENV["HUB_URL"]

  Capybara::Selenium::Driver.new app, browser: :chrome, options: options
end

RSpec.configure do |config|
  # React on Rails configuration
  ReactOnRails::TestHelper.configure_rspec_to_compile_assets config

  # Devise configuration
  config.include Devise::Test::ControllerHelpers, type: :controller
  config.include Devise::Test::IntegrationHelpers, type: :request

  # System tests configuration
  config.before :each, type: :system do |example|
    driven_by :chrome_headless
    Capybara.app_host = "http://#{IPSocket.getaddress Socket.gethostname}:3000"
    Capybara.server_host = IPSocket.getaddress Socket.gethostname
    Capybara.server_port = 3000
  end

  # Schema setup
  config.before :all do
    execute_sql! "DROP SCHEMA IF EXISTS layers CASCADE"
    ActiveRecord::Base.connection_db_config.configuration_hash[:schema_search_path]
                      .split(",")
                      .each { |s| execute_sql! "CREATE SCHEMA IF NOT EXISTS #{s}" }
  end

  # Basic RSpec Rails configuration
  config.use_transactional_fixtures = false
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!

  # Include common modules
  config.include FactoryBot::Syntax::Methods
  config.extend ControllerMacros, type: :controller
  config.include RequestHelpers, type: :request
  config.before { EncryptionHelpers.setup_encryption }

  # Job queue adapter
  Rails.application.config.active_job.queue_adapter = :test
end
