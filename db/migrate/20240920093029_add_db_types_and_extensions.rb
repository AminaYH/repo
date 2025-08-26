# frozen_string_literal: true

class AddDbTypesAndExtensions < ActiveRecord::Migration[7.1]
  def up
    execute "CREATE EXTENSION IF NOT EXISTS unaccent WITH SCHEMA public;"
    execute "CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;"
    execute "CREATE TYPE public.area_impact AS (h integer, area double precision );"
    execute "CREATE TYPE public.length_impact AS (h integer, length double precision );"
  end

  def down
    execute "DROP TYPE public.area_impact;"
    execute "DROP TYPE public.length_impact;"
  end
end
