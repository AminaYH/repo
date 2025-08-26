# frozen_string_literal: true

require "simplecov"
require "database_cleaner"
require "devise/test_helpers"
require "pundit/rspec"
require "shoulda/matchers"

RSpec.configure do |config|
  # Core RSpec configuration
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.example_status_persistence_file_path = "spec/examples.txt"
  config.disable_monkey_patching!
  config.default_formatter = "doc" if config.files_to_run.one?
  config.order = :random
  Kernel.srand config.seed

  def init_env
    Role.find_or_create_by name: "keyros", precedence: 0
    Role.find_or_create_by name: "owner", precedence: 10
    Role.find_or_create_by name: "admin", precedence: 20
    Role.find_or_create_by name: "editor", precedence: 30
    Role.find_or_create_by name: "operator", precedence: 50
    Role.find_or_create_by name: "commentator", precedence: 70
    Role.find_or_create_by name: "user", precedence: 90

    Organisation.find_or_create_by name: "Public"
  end

  # Database Cleaner configuration
  config.before :suite do
    FactoryBot.reload
    DatabaseCleaner.clean_with :truncation, except: %w[flipper]

    init_env
  end

  # Database strategies
  def use_truncation_strategy
    drop_feature_tables!
    DatabaseCleaner.strategy = :truncation
  end

  def use_transaction_strategy
    DatabaseCleaner.strategy = :transaction
  end

  def drop_feature_tables!
    Layer.feature_class_tables.each { |t| execute_sql! "DROP TABLE IF EXISTS #{t}" }
    Layer.connection.indexes("layers").each { |index| Layer.connection.remove_index "layers", name: index.name }
  end

  config.before do
    DatabaseCleaner.strategy = :transaction
    DatabaseCleaner.start
  end

  config.after do
    DatabaseCleaner.clean
    ActiveRecord::Base.connection_handler.clear_active_connections!
  end

  # Special cases
  config.before :each, :features do
    drop_feature_tables!
    use_truncation_strategy
  end
  config.after :each, :features do
    use_transaction_strategy
    init_env
  end
  config.before(:each, :js) { use_truncation_strategy }
  config.after :each, :js do
    use_transaction_strategy
    init_env
  end

  # Shoulda Matchers
  Shoulda::Matchers.configure do |config|
    config.integrate do |with|
      with.test_framework :rspec
      with.library :rails
    end
  end

  config.include Shoulda::Matchers::ActiveModel, type: :model
  config.include Shoulda::Matchers::ActiveRecord, type: :model
end
