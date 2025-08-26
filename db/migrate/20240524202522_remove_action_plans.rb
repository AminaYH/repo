# frozen_string_literal: true

class RemoveActionPlans < ActiveRecord::Migration[7.1]
  def change
    drop_table "value_modificators", force: :cascade do |t|
      t.bigint "action_plan_effect_id", null: false
      t.string "modificator_type"
      t.integer "add_value"
      t.string "replace_by_value"
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.index ["action_plan_effect_id"], name: "index_value_modificators_on_action_plan_effect_id"
    end

    drop_table "action_plans", force: :cascade do |t|
      t.bigint "action_plan_type_id", null: false
      t.string "name"
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.bigint "layer_id"
      t.index ["action_plan_type_id"], name: "index_action_plans_on_action_plan_type_id"
      t.index ["layer_id"], name: "index_action_plans_on_layer_id"
    end

    drop_table "action_plan_types", force: :cascade do |t|
      t.string "name"
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
    end

    drop_table "action_plan_resources", force: :cascade do |t|
      t.string "name"
      t.integer "quantity", default: 0, null: false
      t.bigint "action_plan_id", null: false
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.index ["action_plan_id"], name: "index_action_plan_resources_on_action_plan_id"
    end
    drop_table "action_plan_effects", force: :cascade do |t|
      t.bigint "action_plan_id", null: false
      t.string "attribute_name"
      t.integer "delay"
      t.integer "effect_duration"
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.index ["action_plan_id"], name: "index_action_plan_effects_on_action_plan_id"
    end
  end
end
