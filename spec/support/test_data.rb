# spec/support/test_data.rb
RSpec.configure do |config|
  config.before :each do
    # Create required roles if they don't exist
    Role.find_or_create_by name: "keyros", precedence: 0
    Role.find_or_create_by name: "owner", precedence: 10
    Role.find_or_create_by name: "admin", precedence: 20
    Role.find_or_create_by name: "user", precedence: 90
    Role.find_or_create_by name: "editor", precedence: 30
  end
end
