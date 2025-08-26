# frozen_string_literal: true

module FlashRailsMessages
  class Base
    # BOOTSTRAP FRAMEWORK
    # =========================================

    def alert_element type, message
      flash_message = case message.class.to_s
                        when "String"
                          message
                        when "Array"
                          message.join("<br>")
                        else
                          message.to_s
                      end
      content_tag :div, alert_options(type) do
        content = ActiveSupport::SafeBuffer.new
        content += close_element if options.fetch :dismissible, false
        content += flash_message.html_safe
        content
      end
    end

    def close_element
      content_tag :button, type: "button", class: "btn-close", "data-bs-dismiss": "alert" do
        content_tag(:span, "".html_safe, "aria-hidden": "true") + content_tag(:span, "Close", class: "sr-only")
      end
    end

    def default_alert_classes
      "alert"
    end

    def alert_type_classes
      {
        success: "alert-success",
        notice: "alert-success",
        alert: "alert-danger",
        error: "alert-danger"
      }
    end

    def custom_alert_classes
      "alert-dismissible" if options.fetch :dismissible, false
    end
  end
end
