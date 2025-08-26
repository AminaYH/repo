# frozen_string_literal: true

# Hide Puma start up notification
Capybara.server = :puma, {Silent: true}

RSpec.configure do |config|
  config.before :each, type: :system { driven_by :rack_test }

  config.before :each, :js, :js, type: :system do
    if ENV["SELENIUM_URL"].present?

      # Make the test app listen to outside requests, for the remote Selenium instance.
      Capybara.server_host = "0.0.0.0"

      # Specify the driver
      driven_by :selenium, using: :chrome, screen_size: [1400, 2000], options: {url: ENV["SELENIUM_URL"]}

      # Get the application container's IP
      ip = Socket.ip_address_list.find(&:ipv4_private?).ip_address

      # Use the IP instead of localhost so Capybara knows where to direct Selenium
      host! "http://#{ip}:#{Capybara.server_port}"
    else
      # Otherwise, use the local machine's chromedriver
      driven_by :selenium_chrome_headless
    end
  end
end
