# frozen_string_literal: true

require "selenium-webdriver"
firefox_capabilities = Selenium::WebDriver::Remote::Capabilities.firefox(
  browser_name: "firefox",
  javascript_enabled: true,
  css_selectors_enabled: true,
  takes_screenshot: false,
  native_events: true,
  rotatable: false,
  firefox_profile: nil,
  proxy: nil,
  marionette: true,
  timeouts: {}
)
Capybara.register_driver :firefox_headless do |app|
  if ENV["SELENIUM_URL"]
    Capybara::Selenium::Driver.new(
      app,
      browser: :remote,
      url: ENV["SELENIUM_URL"],
      desired_capabilities: firefox_capabilities
    )
  else
    Capybara::Selenium::Driver.new app, browser: :firefox, desired_capabilities: firefox_capabilities
  end
end

Capybara.app_host = "http://e2e:3000"
Capybara.server_host = "e2e"
Capybara.server_port = 3000
Capybara.default_driver = :firefox_headless
Capybara.javascript_driver = :firefox_headless
Selenium::WebDriver.for :remote, url: ENV.fetch("SELENIUM_URL", nil), desired_capabilities: firefox_capabilities
