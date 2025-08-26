# frozen_string_literal: true

require "simplecov-lcov"
SimpleCov.start "rails" do
  # any custom configs like groups and filters can be here at a central place
  enable_coverage :branch
  SimpleCov::Formatter::LcovFormatter.config.report_with_single_file = true
  if ENV["CI"]
    formatter SimpleCov::Formatter::MultiFormatter.new(
      [
        SimpleCov::Formatter::SimpleFormatter,
        SimpleCov::Formatter::HTMLFormatter
      ]
    )
  else
    formatter SimpleCov::Formatter::MultiFormatter.new(
      [
        SimpleCov::Formatter::SimpleFormatter,
        SimpleCov::Formatter::HTMLFormatter,
        SimpleCov::Formatter::LcovFormatter
      ]
    )
  end
end
