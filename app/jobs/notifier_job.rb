# frozen_string_literal: true

class NotifierJob < ApplicationJob
  queue_as :default

  def perform(*_args)
    ActionCable.server.broadcast "chat_1", sent_by: "Paul", body: "This is a cool chat app."
  end
end
