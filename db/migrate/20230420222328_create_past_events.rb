# frozen_string_literal: true

class CreatePastEvents < ActiveRecord::Migration[7.0]
  def up
    ForecastBulletin.all.find_each do |fb|
      event = fb.create_event "created", force: true
      event.update occured_at: fb.created_at
    end
    ForecastBulletin.where("created_at != updated_at").all.find_each do |fb|
      event = fb.create_event "updated", force: true
      event.update occured_at: fb.updated_at
    end

    ResultRegistering.all.find_each(&:create_event)

    FeatureResultOverride.includes(:feature_result)
                         .find_each do |fr|
      fr.feature_result.create_override_event if fr.feature_result
    end
  end

  def down
    Event::ForecastBulletin.delete_all
    Event::FeatureResultOverride.delete_all
  end
end
