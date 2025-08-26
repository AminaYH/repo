# frozen_string_literal: true

##
# Represents an interval of time
class TimeInterval
  attr_accessor :from, :to, :color

  include Serializable
end
