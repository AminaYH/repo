# frozen_string_literal: true

# == Schema Information
#
# Table name: events
#
#  id                                                                  :bigint           not null, primary key
#  action(The action that the event is about)                          :string           not null
#  created_by_type                                                     :string
#  details(The details of the event)                                   :jsonb            not null
#  eventable_type                                                      :string           not null
#  occured_at(The date and time when the event occured)                :datetime         not null
#  type(The type of the event)                                         :string           not null
#  created_at                                                          :datetime         not null
#  updated_at                                                          :datetime         not null
#  created_by_id(The user or service who created the event)            :bigint
#  eventable_id(The object that the event is about)                    :bigint           not null
#  forecast_bulletin_id(The forecast bulletin that the event is about) :bigint
#  organisation_id                                                     :bigint
#
# Indexes
#
#  index_events_on_created_by_type_and_created_by_id  (created_by_type,created_by_id)
#  index_events_on_eventable_type_and_eventable_id    (eventable_type,eventable_id)
#  index_events_on_forecast_bulletin_id               (forecast_bulletin_id)
#  index_events_on_occured_at                         (occured_at)
#  index_events_on_organisation_id                    (organisation_id)
#  index_events_on_type                               (type)
#
# Foreign Keys
#
#  fk_rails_...  (forecast_bulletin_id => forecast_bulletins.id)
#  fk_rails_...  (organisation_id => organisations.id)
#
class Event < ApplicationRecord
  # Load descendants
  Dir[Rails.root.join("app/models/event/*.rb")].each { |f| require_dependency f }

  TITLE = nil
  EVENT_ICON = "fas fa-question-circle"

  belongs_to :created_by, polymorphic: true, inverse_of: :activities, optional: true
  belongs_to :eventable, polymorphic: true, inverse_of: :events, optional: false
  belongs_to :forecast_bulletin, optional: true, inverse_of: :activities, class_name: "::ForecastBulletin"
  belongs_to :organisation
  validates :type, presence: true
  validates :occured_at, presence: true

  scope :of_types, -> type { where(type:) }
  scope :created_by, -> created_by { where(created_by:) }
  scope :having_occured_at, -> occured_at { where(occured_at:) }
  scope :having_details, -> details { where(details:) }

  scope :between, -> start_date, end_date { where(occured_at: start_date..end_date) }

  before_validation :set_occured_at
  after_save :broadcast

  def self.ransackable_associations _auth_object = nil
    %w[
      action
      created_by_id
      created_by_type
      forecast_bulletin_id
      occured_at
      type
    ]
  end

  def self.ransackable_attributes _auth_object = nil
    %w[
      action
      created_at
      created_by_id
      created_by_type
      details
      eventable_id
      eventable_type
      forecast_bulletin_id
      id
      occured_at
      type
      updated_at
    ]
  end

  def icon_color
    case action
      when "created"
        "#28a745"
      when "updated"
        "#17a2b8"
      when "destroyed"
        "#dc3545"
      else
        "#6c757d"
    end
  end

  def icon
    case action
      when "created"
        "fas fa-plus-square"
      when "updated"
        "fas fa-edit"
      when "destroyed"
        "fas fa-trash-alt"
      else
        "fas fa-question-circle"
    end
  end

  ransacker :occured_at do
    Arel.sql "date(occured_at)"
  end

  def title
    self.class::TITLE
  end

  private

  def set_occured_at
    self.occured_at ||= Time.zone.now
  end

  def broadcast
    EventChannel.broadcast_to(
      forecast_bulletin || :all,
      # Render the jbuilder template
      event: self
    )
  end
end
