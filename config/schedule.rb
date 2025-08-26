# frozen_string_literal: true

# Run: whenever --update-crontab
# Use this file to easily define all of your cron jobs.
# @see https://github.com/javan/whenever

ENV.each { |k, v| env k, v } # SEE: https://github.com/javan/whenever/issues/656#issuecomment-239111064
set :output, "/proc/1/fd/1"
set :chronic_options, hours24: true # rubocop:disable Naming/VariableNumber
set :environment, ENV["RAILS_ENV"] || ENV["RACK_ENV"] || "development"

# NOTE: Rails env is not loaded, so Settings are not accessible
BACKUP_TIME = ENV["BACKUP_TIME"] || "03:00"
OLD_JOBS_PURGE_TIME = ENV["OLD_JOBS_PURGE_TIME"] || "04:00"
SWIMWATER_SHIFT_TIME = ENV["SWIMWATER_SHIFT_TIME"] || "19:30"

# every 1.day, at: BACKUP_TIME do
#   rake "projections:backup"
# end

every 1.day, at: OLD_JOBS_PURGE_TIME do
  rake "projections:purge_old_jobs"
end

every 1.day, at: SWIMWATER_SHIFT_TIME do
  rake "projections:swimwater_shift_time"
end
