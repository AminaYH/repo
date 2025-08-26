# frozen_string_literal: true

# lib/tasks/custom_seed.rake
namespace :db do
  task rm_layers: :environment do
    execute_sql!(
      "
    SELECT table_name
      FROM information_schema.tables
    WHERE table_schema='layers'
      AND table_type='BASE TABLE';
    "
    ).each do |result|
      execute_sql! "DROP TABLE #{result["table_name"]} CASCADE"
    end
    execute_sql! 'DROP INDEX IF EXISTS "ecoles_maternelles_features_wkb_geometry_geom_idx"'
  end

  namespace :seed do
    Dir[Rails.root.join("db/seeds/*.rb")].each do |filename|
      task_name = File.basename filename, ".rb"
      desc "Seed #{task_name}, based on the file with the same name in `db/seeds/*.rb`"
      task task_name.to_sym => :environment do
        load filename if File.exist? filename
      end
    end

    desc "Seed the demo data"
    task demo: ["db:seed:demo_v1"]
    namespace :demo do
      desc "Replant the demo data"
      task replant: ["db:seed:demo_v1:replant"]
    end

    namespace :demo_v1 do
      task replant: ["db:rm_layers", "schema:load", "db:seed", "db:seed:demo_v1"]
    end
  end
end
