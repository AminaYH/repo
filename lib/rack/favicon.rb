# frozen_string_literal: true

module Rack
  class Favicon
    def initialize app
      @app = app
    end

    def call env
      case env["PATH_INFO"]
        when "/favicon.ico"
          # return the favicon
          [
            200,
            {"Content-Type" => "image/x-icon"},
            [::File.read(Rails.root.join("app/assets/images/favicon.ico"))]
          ]
        else
          @app.call env
      end
    end
  end
end
