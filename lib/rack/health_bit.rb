# frozen_string_literal: true

module Rack
  class HealthBit
    def initialize app
      @app = app
    end

    def call env
      case env["PATH_INFO"]
        when "/health"
          return ::HealthBit.rack.call env
      end
      @app.call env
    end
  end
end
