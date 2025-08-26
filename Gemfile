# frozen_string_literal: true

source "https://rubygems.org"
# source 'https://my.diffend.io/protect/gems'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby "3.3.0"

# Bundle edge Rails instead: gem 'rails', github: 'rails/rails'
gem "rails", "~> 8.0", ">= 8.0.0"
# Use postgresql as the database for Active Record
gem "pg", ">= 0.18", "< 2.0"
# Use Puma as the app server
gem "puma", ">= 6.4.3"
# Use SCSS for stylesheets
gem "sass-rails" # , '~> 6.0'
# Use Uglifier as compressor for JavaScript assets
# gem "uglifier", ">= 1.3.0"
gem "terser", "~> 1.2"

# See https://github.com/rails/execjs#readme for more supported runtimes
# gem 'mini_racer', platforms: :ruby
# Use CoffeeScript for .coffee assets and views
gem "coffee-rails" # , '~> 5.0'
gem "turbo-rails", ">= 2.0.12"
# Build JSON APIs with ease. Read more: https://github.com/rails/jbuilder
gem "jbuilder" # , '~> 2.5'
# Use Redis adapter to run Action Cable in production
gem "redis" # , '~> 4.0'
# Use ActiveModel has_secure_password
# gem 'bcrypt', '~> 3.1.7'
# Use ActiveStorage variant
gem "image_processing", ">= 1.2"
gem "mini_magick", "~> 4.8"

# Use Capistrano for deployment
# gem 'capistrano-rails', group: :development

# Reduces boot times through caching; required in config/boot.rb
gem "activerecord_json_validator", ">= 2.1.4" # , '~> 2.0.0'
gem "activerecord-postgis-adapter", ">= 8.0.2" # , '~> 6.0.0'
gem "activeresource"
gem "amazing_print"
gem "autoprefixer-rails"
gem "aws-sdk-s3", require: false
gem "bootsnap", ">= 1.4.9", require: false
gem "bootstrap", "~> 5.1.0"
gem "bootstrap4-datetime-picker-rails"
gem "bootstrap_form", "~> 5.0", ">= 5.0.0"
gem "color_gradient"
gem "config"
gem "coverband"
gem "csv"
gem "database_validations"
gem "data-confirm-modal"
gem "devise"
gem "devise_ldap_authenticatable"
gem "devise_saml_authenticatable", "~> 2.0.0"
gem "devise-security", ">= 0.18.0"
gem "dry-core"
gem "faker", "~> 3.1" # For seed to work we need faker
gem "flash_rails_messages"
gem "flipper"
gem "flipper-active_record", ">= 0.28.1"
gem "flipper-redis"
gem "flipper-ui", ">= 1.3.3"
gem "font-awesome-rails"
gem "guard-compat", "~> 1.2"
gem "health_bit"
gem "i18n-js"
gem "jquery-rails", ">= 4.6.0"
gem "jsonb_accessor"
gem "kaminari"
gem "loaf"
gem "lograge", ">= 0.13.0"
# gem "mini_racer", ">=0.9.0"
gem "momentjs-rails"
gem "net-http"
gem "net-ldap"
gem "oj", "~> 3.16"
gem "olive_branch", "~> 4.0", ">= 4.0.0"
gem "parallel", ">=1.24.0"
gem "pgreset"
gem "phonelib"
gem "popper_js"
gem "pundit", ">= 2.3.1"
gem "rack-attack"
gem "rails-i18n", ">= 8.0.0"
gem "ransack"
gem "rdiscount"
gem "react_on_rails", "= 14.0.0"
gem "resque", ">= 2.7.0"
gem "resque-retry"
gem "resque-scheduler", ">= 4.11.0"
gem "rest-client", "~>2.1.0"
gem "rexml", "~> 3.2.7"
gem "rgeo-activerecord"
gem "rgeo-geojson"
gem "rolify"
gem "roo"
gem "rubyzip", ">= 1.0.0"
gem "seedbank"
gem "sentry-rails", ">= 5.22.2"
gem "sentry-ruby"
gem "shakapacker", "= 8.0.1"
gem "silencer", require: false
gem "uri", ">= 0.12.2"
gem "warden"
gem "whenever", require: false

group :development, :test do
  # Call 'byebug' anywhere in the code to stop execution and get a debugger console
  gem "byebug", platforms: %i[mri mingw x64_mingw]
  gem "caliber", "~> 0.67.0"
  gem "letter_opener_web", "~> 3.0"
  gem "rubocop", ">= 1.63.0"
  gem "rubocop-rails", ">= 2.29.0"
  gem "rubocop-rspec", ">= 2.29.0", require: false
end

group :development do
  gem "annotaterb"
  gem "bullet"
  gem "bundle-audit"
  gem "copyright-header"
  gem "htmlbeautifier"
  gem "license_finder", ">= 7.2.0" # , '~> 6.0'
  gem "listen" # , '>= 3.0.5', '< 3.2'
  gem "rails-erd"
  gem "web-console", ">= 4.2.0"
end

group :test do
  # Adds support for Capybara system testing and selenium driver
  gem "capybara", ">= 3.38.0", "< 4.0"
  gem "cucumber-rails", ">= 3.1.1", require: false
  gem "webdrivers", "~> 5.0", ">= 5.0.0"
  # Easy installation and use of chromedriver to run system tests with Chrome
  gem "database_cleaner"
  gem "database_cleaner-active_record"
  gem "factory_bot_rails", ">= 6.5.0"
  gem "guard-cucumber", "~> 3.0.0"
  gem "guard-rspec", require: false
  gem "parallel_tests"
  gem "rspec"
  gem "rspec_junit_formatter"
  gem "rspec-rails"
  gem "selenium-webdriver", ">= 4.20.0"
  gem "shoulda-matchers", "~> 6.5"
  gem "simplecov"
  gem "simplecov-lcov"
  gem "spring"
  gem "spring-commands-cucumber"
  gem "spring-commands-rspec"
  # gem 'spring-watcher-listen', '~> 2.0.0'
end

# Load plugins
Dir.glob(File.expand_path("plugins/*", __dir__)).each do |path|
  gem File.basename(path), path: path if File.exist? File.join(path, "Gemfile")
end

gem "toml", "~> 0.3.0"

gem "devise-async", "~> 1.0"

gem "msgpack", "1.8.0"
gem "seven_zip_ruby", "~> 1.3"
