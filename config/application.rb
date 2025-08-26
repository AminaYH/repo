# frozen_string_literal: true

require_relative "boot"

require "rails/all"
# require 'roo'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

def execute_sql! sql, binds = []
  ActiveRecord::Base.connection_pool.with_connection { |con| con.exec_query sql, "SQL", binds }
end

def execute_sql_file! sql_file_path
  db_config = Rails.configuration.database_configuration[Rails.env]
  cmd = [
    "PGPASSWORD='#{db_config["password"]}'",
    "psql",
    "-h #{db_config["host"] || "localhost"}",
    "-U #{db_config["username"]}",
    "-d #{db_config["database"]}",
    "-f #{sql_file_path}"
  ].join(" ")

  system cmd
end

def download_public_file_to_local url, local_path
  URI.open(url) { |remote_file| File.binwrite local_path, remote_file.read }
end

module Sgv
  class Application < Rails::Application
    # @see https://github.com/rails/rails/issues/38695#issuecomment-763588402
    ActiveRecord::Tasks::DatabaseTasks.structure_dump_flags = ["--clean", "--if-exists"]
    # Dump extensions, too
    ActiveRecord.dump_schemas = :all

    # Load custom Rack middleware
    Dir.glob(Rails.root.join("lib/rack/*")).each { |f| require f }
    config.hosts << "ui"
    config.hosts << "localhost"
    config.hosts << Settings.host.gsub(%r(https?://), "") if Settings.host.present?
    config.hosts += Settings.extra_hosts.map { |host| host.gsub %r(https?://), "" } if Settings.extra_hosts.present?

    Flipper.configure { |config| config.default { Flipper.new Flipper::Adapters::ActiveRecord.new } }

    config.action_dispatch.parameter_filter = %w[api_token password password_confirmation]

    ActionMailer::Base.smtp_settings = {
      address: Settings.mailer_server,
      user_name: Settings.mailer_email,
      password: Settings.mailer_password,
      port: Settings.mailer_port,
      authentication: :login,
      domain: "keyros.org",
      enable_starttls_auto: true
    }
    config.action_mailer.default_options = {
      from: "Keyros <#{Settings.mailer_email}>",
      reply_to: Settings.mailer_replyto || Settings.mailer_email
    }
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.default_url_options = {host: ("https://" + Settings.host)}
    config.action_mailer.perform_deliveries = true
    config.action_mailer.raise_delivery_errors = true

    if Rails.env.development?
      def eager_load!
        Zeitwerk::Loader.eager_load_all
      end
    end

    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.1

    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration can go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded after loading
    # the framework and any gems in your application.
    config.generators do |g|
      g.assets false
      g.orm             :active_record
      g.template_engine :erb
      g.test_framework  :rspec, fixture: false
    end
    config.assets.css_compressor = nil
    config.assets.compile = true
    config.assets.paths << Rails.root.join("app/assets/fonts")
    config.assets.paths << Rails.root.join("lib/themes/sufee-admin-dashboard/assets")
    config.assets.paths << Rails.root.join("lib/themes/sufee-admin-dashboard/images")
    # config.assets.paths << Rails.root.join("app/node_modules/@fortawesome/fontawesome-free")

    config.assets.precompile += %w[.svg .eot .woff .ttf .svg .sass .scss .css .png]
    config.assets.precompile += %w[application.css]

    config.autoload_paths << Rails.root.join("app/validators")

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib ignore: %w[assets tasks themes]

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    Dir.glob("plugins/*/db/migrate").each { |path| config.paths["db/migrate"] << path }

    Dir.glob("plugins/*/app/config/locales").each do |path|
      config.i18n.load_path += Dir[Rails.root.join(path, "*.{rb,yml}")]
    end

    config.i18n.load_path += Dir[Rails.root.join("my/locales/*.{rb,yml}")]

    # Allowlist locales available for the application
    I18n.available_locales = %I[en fr]

    # Set default locale to something other than :en
    I18n.default_locale = :fr

    config.to_prepare do
      Devise::SessionsController.layout "empty"
      Devise::PasswordsController.layout "empty"
      Devise::ConfirmationsController.layout "empty"
      Devise::Mailer.layout "mailer"
    end

    config.active_record.schema_format = :sql
    config.active_record.index_nested_attribute_errors = true

    config.active_job.queue_adapter = :resque
    Resque.redis = Redis.new host: Settings.redis_host, password: Settings.redis_password

    excluded_routes = lambda { |env|
      return true if env["PATH_INFO"].match? %r(^/layers/\d+/features|/features/.+\.json|/users/saml)

      # discard ransack params
      env["QUERY_STRING"].match(/q\[|q%5B/)
    }
    config.middleware.use OliveBranch::Middleware,
                          inflection: "camel",
                          exclude_params: excluded_routes,
                          exclude_response: excluded_routes,
                          # @see https://github.com/vigetlabs/olive_branch#troubleshooting
                          content_type_check: -> _content_type { true }

    ActiveRecord::SchemaDumper.ignore_tables = [/_features$/]

    # add plugins directories to migrations
    # add plugins directories to components

    PLUGINS_PATH = Rails.root.join "plugins"

    if PLUGINS_PATH.exist?
      Dir.foreach PLUGINS_PATH do |filename|
        next unless Rails.root.join("plugins", filename, "db/migrate").directory?

        next if ["./.."].include? filename

        config.paths["db/migrate"] << "plugins/#{filename}/db/migrate"
      end
    end

    config.middleware.insert_before 0, Rack::Favicon
    config.middleware.insert_before 0, Rack::HealthBit

    config.active_record.encryption.primary_key = ENV.fetch "ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY", nil
    config.active_record.encryption.deterministic_key = ENV.fetch "ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY", nil
    config.active_record.encryption.key_derivation_salt = ENV.fetch "ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT", nil

    config.active_storage.analyzers = []

    config.disable_geoserver = ENV.fetch "DISABLE_GEOSERVER", false
  end

  if Settings.track_coverage
    require "coverband"
    Coverband.configure
    Coverband.start
  end
end
