# frozen_string_literal: true

class AddUuidToLayers < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :uuid, :uuid, default: "uuid_generate_v4()", null: false
  end
end
