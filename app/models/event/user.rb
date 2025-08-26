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
  class User < Event
    before_validation :set_user

    TITLE = "Login"
    EVENT_ICON = "fas fa-sign-in-alt"
    EVENT_COLOR = "cyan"

    def icon
      Event::User::EVENT_ICON
    end

    def icon_color
      Event::User::EVENT_COLOR
    end

    private

    def set_user
      self.type = "Event::User"
      self.created_by = eventable
      self.organisation = Organisation.public_org
      self.action = "login"
      self.details = "#{eventable.username} logged in"
    end
  end
end
