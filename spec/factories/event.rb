# frozen_string_literal: true

FactoryBot.define do
  factory :event do
    details { {"MyString" => "MyString"} }
    created_by { create :user }
    type { "Event::ForecastBulletin" }
    eventable { create :forecast_bulletin }
    action { "created" }
    organisation
    initialize_with { (type || "Event").constantize.new attributes }
  end
end
