# frozen_string_literal: true

namespace :diagram do
  task :auto_generate_diagram do # rubocop:disable Rails/RakeEnvironment
    options = RailsERD.options

    options[:exclude] += Layer.all.map(&:feature_class).map(&:to_s) if defined?(Layer) && Layer.table_exists?
    RailsERD.options = options
    RailsERD.load_tasks
  end
end

# Run this rake task after rails db:migrate
if Rake.application.top_level_tasks.include?("db:migrate") && Rails.env.development?
  Rake::Task["diagram:auto_generate_diagram"].invoke
else
  # Run only on rails db:migrate on development environment
end
