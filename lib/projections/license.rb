# frozen_string_literal: true

module Projections
  class License
    # Returns the expiration date of the license.
    #
    # If the expiration date is missing, an error message is logged and captured by Sentry.
    #
    # @return [Date, nil] The expiration date of the license, or nil if it is missing.
    def self.expiration_date
      if Settings.license.expiration_date.blank?
        Rails.logger.error "License expiration date missing"
        Sentry.capture_message "License expiration date missing"
        return
      end
      Settings.license.expiration_date
    end

    # Checks if the license is expired.
    #
    # Returns:
    # - true if the license is expired
    # - false if the license is not expired
    def self.expired?
      return true if expiration_date.blank?

      if expiration_date < Time.zone.now
        Rails.logger.error "License is expired since " + expiration_date.to_s
        Sentry.capture_message "License is expired since " + expiration_date.to_s
        return true
      end

      false
    end

    # Checks the license status.
    #
    # Raises a Missing error if the license is missing in production environment
    #                           and the expiration date is blank.
    # Raises an Expired error if the license is expired in production environment.
    def self.check!
      fail Missing if Rails.env.production? && expiration_date.blank?
      fail Expired if Rails.env.production? && expired?
    end

    class Expired < StandardError; end
    class Missing < StandardError; end
    class Invalid < StandardError; end
  end
end
