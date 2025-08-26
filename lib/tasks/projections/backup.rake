# frozen_string_literal: true

namespace :projections do
  task backup: :environment do
    # if param "async", perform later, otherwise, perform now
    if ENV["async"]
      Projections::BackupJob.perform_later
      puts "Backup job enqueued"
    else
      Projections::BackupJob.perform_now
      puts "Backup job performed"
    end
  end
end
