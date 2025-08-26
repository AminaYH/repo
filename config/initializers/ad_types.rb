# frozen_string_literal: true

# https://ognjen.io/devise-ldap-and-database/
# This is the static module that keeps track of which user logged in from which
# server. I'm sure there is a better way to do this but this is the simplest and
# cleanest I came up with in the time I had.
module AdTypes
  @@list = Hash.new

  def self.get_list
    @@list
  end

  def self.set_list key, value
    @@list[key] = value
  end
end
