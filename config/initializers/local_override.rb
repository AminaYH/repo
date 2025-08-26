# frozen_string_literal: true

# https://ognjen.io/devise-ldap-and-database/
require "devise/strategies/authenticatable"

module Devise
  module Strategies
    class LocalOverride < Authenticatable
      def valid?
        true
      end

      def authenticate!
        return fail unless params[:user]

        user = User.find_by username: params[:user][:username]
        return fail unless user && !user.is_ad? && user.valid_password?(params[:user][:password])

        # Check if the user exists, is able to log in and the password is valid.
        success! user
      end
    end
  end
end

Warden::Strategies.add :local_override, Devise::Strategies::LocalOverride
# Register the strategy with Warden so that Devise can use it.

# src: https://gist.github.com/r00k/906356
