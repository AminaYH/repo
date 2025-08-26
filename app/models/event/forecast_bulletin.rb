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
class Event
  class ForecastBulletin < Event
    TITLE = "Bulletin created"
    EVENT_ICON = "fas fa-calendar"
    EVENT_COLOR = "orange"

    def icon
      case action
        when "created"
          "fas fa-calendar-plus"
        when "updated", "result_registering.completed", "result_registering.processing"
          "fas fa-calendar-check"
        when "destroyed"
          "fas fa-calendar-minus"
        when "result_registering.completed_with_errors"
          "fas fa-calendar-times"
        else
          "fas fa-calendar"
      end
    end

    def icon_color
      case action
        when "created", "result_registering.completed"
          "#28a745" # green
        when "updated", "result_registering.completed_with_errors"
          "#ffc107" # yellow
        when "destroyed"
          "#dc3545" # red
        else
          "#6c757d" # grey
      end
    end
  end
end
