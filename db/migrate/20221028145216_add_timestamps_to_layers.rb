# frozen_string_literal: true

class AddTimestampsToLayers < ActiveRecord::Migration[6.0]
  def change
    add_timestamps :layers, null: true
    Layer.update_all created_at: Time.zone.now, updated_at: Time.zone.now
    change_column_null :layers, :created_at, false
    change_column_null :layers, :updated_at, false
  end
end
