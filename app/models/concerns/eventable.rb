module Eventable
  extend ActiveSupport::Concern

  included do
    has_many :events, as: :eventable, dependent: nil, inverse_of: :eventable
    after_create { |model| model.__send__ :create_event, "created" } # rubocop:disable Style/SendWithLiteralMethodName
    after_update { |model| model.__send__ :create_event, "updated" } # rubocop:disable Style/SendWithLiteralMethodName
    after_destroy { |model| model.__send__ :create_event, "destroyed", {force: true} } # rubocop:disable Style/SendWithLiteralMethodName
    attr_accessor :created_by

    def not_significant
      %w[updated_at].freeze
    end

    def event_details
      ""
    end

    def event_type
      "Event::#{self.class}"
    end

    def create_event action, opts = {force: false}
      return if !opts[:force] && (previous_changes.keys - not_significant).empty?

      Event.create! eventable: self, type: event_type, created_by:, details: event_details, action:, organisation:
    end
  end
end
