# frozen_string_literal: true

require "active_support/core_ext/integer/time"

Rails.application.configure do
  config.after_initialize do
    Bullet.enable        = false
    Bullet.alert         = false
    Bullet.bullet_logger = true
    Bullet.console       = true
    # Bullet.growl         = true
    Bullet.rails_logger  = true
    Bullet.add_footer    = true
  end

  # Settings specified here will take precedence over those in config/application.rb.

  # In the development environment your application's code is reloaded any time
  # it changes. This slows down response time but is perfect for development
  # since you don't have to restart the web server when you make code changes.
  config.enable_reloading = true

  # Do not eager load code on boot.
  config.eager_load = false

  config.action_cable.url = "ws://localhost:8081/cable"
  config.action_cable.allowed_request_origins = [%r(http://*), %r(https://*)]
  config.web_console.allowed_ips = ["172.18.0.0/12", "192.168.0.0/16"]

  # Show full error reports.
  config.consider_all_requests_local = true
  if File.file?("/.dockerenv") == true
    host_ip = `/sbin/ip route|awk '/default/ { print $3 }'`.strip
    config.web_console.allowed_ips << host_ip
  end
  # config.autoloader = :zeitwerk

  # Enable server timing
  config.server_timing = true

  # Enable/disable caching. By default caching is disabled.
  # Run rails dev:cache to toggle caching.
  if Rails.root.join("tmp/caching-dev.txt").exist?
    config.action_controller.perform_caching = true
    config.action_controller.enable_fragment_cache_logging = true

    config.cache_store = :redis_cache_store, {url: ENV.fetch("REDIS_URL", "redis://redis:6379/1")}

    config.public_file_server.headers = {"Cache-Control" => "public, max-age=#{2.days.to_i}"}
  else
    config.action_controller.perform_caching = false

    config.cache_store = :null_store
  end

  # Store uploaded files on the local file system (see config/storage.yml for options)
  config.active_storage.service = if Settings.aws_s3_bucket && Settings.aws_access_key_id
                                    :amazon
                                  elsif Settings.scw_s3_bucket && Settings.scw_access_key_id
                                    :scaleway
                                  else
                                    :local
                                  end

  # Don't care if the mailer can't send.
  unless Settings.mailer_password
    config.action_mailer.delivery_method = :letter_opener_web
    config.action_mailer.perform_deliveries = true
  end
  config.action_mailer.raise_delivery_errors = false
  config.action_mailer.perform_caching = false

  # Print deprecation notices to the Rails logger.
  config.active_support.deprecation = :log

  # Raise exceptions for disallowed deprecations.
  config.active_support.disallowed_deprecation = :raise

  # Tell Active Support which deprecation messages to disallow.
  config.active_support.disallowed_deprecation_warnings = []

  config.active_support.to_time_preserves_timezone = :zone

  # Raise an error on page load if there are pending migrations.
  config.active_record.migration_error = :page_load

  # Highlight code that triggered database queries in logs.
  config.active_record.verbose_query_logs = true

  # Highlight code that enqueued background job in logs.
  config.active_job.verbose_enqueue_logs = true

  # Debug mode disables concatenation and preprocessing of assets.
  # This option may cause significant delays in view rendering with a large
  # number of complex assets.
  config.assets.debug = true

  # Suppress logger output for asset requests.
  config.assets.quiet = true

  config.assets.prefix = "/dev-assets"

  # Raises error for missing translations.
  # config.i18n.raise_on_missing_translations = true

  # Annotate rendered view with file names.
  # config.action_view.annotate_rendered_view_with_filenames = true

  # Use an evented file watcher to asynchronously detect changes in source code,
  # routes, locales, etc. This feature depends on the listen gem.
  config.file_watcher = ActiveSupport::EventedFileUpdateChecker
  # Uncomment if you wish to allow Action Cable access from any origin.
  # config.action_cable.disable_request_forgery_protection = true

  # Raise error when a before_action's only/except options reference missing actions
  # config.eager_load_paths += Dir['app/models/*/*.rb']
  config.action_controller.raise_on_missing_callback_actions = true

  ## https://avinmathew.com/using-rails-descendants-method-in-development/
  # config.eager_load_paths += Dir['app/models/*/*.rb']
  # ActiveSupport::Reloader.to_prepare do
  #  Dir['app/models/*/*.rb'].each { |file| require_dependency file }
  # end
  logger           = ActiveSupport::Logger.new STDOUT
  logger.formatter = config.log_formatter
  config.logger = ActiveSupport::TaggedLogging.new logger
end
