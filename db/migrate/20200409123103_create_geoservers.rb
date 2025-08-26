# frozen_string_literal: true

class CreateGeoservers < ActiveRecord::Migration[6.0]
  def change
    create_table :geoservers do |t|
      t.string :name, null: false
      t.string :url, null: false
      t.string :workspace, null: false
      t.string :postgis_datastore
      t.string :env_user, null: false
      t.string :env_password, null: false

      t.timestamps
    end
  end
end
