# frozen_string_literal: true

namespace :projections do
  desc "Purge old forecast analysis jobs"
  task purge_old_jobs: :environment do
    ForecastableModel.all.find_each do |forecastable_model|
      # if param "async", perform later, otherwise, perform now
      if ENV["async"]
        PurgeOldResultDataJob.perform_later forecastable_model, 1.month
        puts "Backup job enqueued"
      else
        PurgeOldResultDataJob.perform_now forecastable_model, 1.month
        puts "Backup job performed"
      end
    end
  end
end
