# frozen_string_literal: true

class CreatePlugins < ActiveRecord::Migration[6.0]
  def change
    create_table :plugins do |t|
      t.string :name
      t.string :version
      t.string :url

      t.timestamps
    end
  end
end
