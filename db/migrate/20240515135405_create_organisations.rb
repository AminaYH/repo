# frozen_string_literal: true

class CreateOrganisations < ActiveRecord::Migration[7.1]
  def change
    create_table :organisations do |t|
      t.string :name
      t.string :workspace
      t.string :license
      t.integer :nb_users
      t.integer :nb_admins
      t.datetime :expire_at
      t.timestamps
    end

    add_reference :users, :organisation, index: true, foreign_key: true
    add_reference :maps, :organisation, index: true, foreign_key: true
    add_reference :layers, :organisation, index: true, foreign_key: true

    Organisation.find_or_create_by name: "Public", workspace: "public"
  end
end
