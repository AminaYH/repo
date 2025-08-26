class VehicleChannel < ApplicationCable::Channel
  def subscribed
    Rails.logger.info "Subscribed to VehicleChannel"
    stream_from "VehicleChannel"
  end
end
