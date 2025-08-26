# frozen_string_literal: true

class CreateEvents < ActiveRecord::Migration[7.0]
  def change
    create_table :events do |t|
      t.string :type, null: false, index: true, comment: "The type of the event"
      t.references :eventable,
                   null: false,
                   polymorphic: true,
                   index: {name: "index_events_on_eventable_type_and_eventable_id"},
                   comment: "The object that the event is about"
      t.string :action, null: false, comment: "The action that the event is about"
      t.datetime :occured_at,
                 null: false,
                 index: true,
                 default: -> { "CURRENT_TIMESTAMP" },
                 comment: "The date and time when the event occured"
      t.jsonb :details, default: {}, null: false, comment: "The details of the event"
      t.references :created_by,
                   polymorphic: true,
                   index: {name: "index_events_on_created_by_type_and_created_by_id"},
                   comment: "The user or service who created the event"
      t.references :forecast_bulletin,
                   null: true,
                   foreign_key: true,
                   index: true,
                   comment: "The forecast bulletin that the event is about"
      t.timestamps
    end
  end
end
