class CreateActionPlanValidityTriggers < ActiveRecord::Migration[6.1]
  def change
    create_table :action_plan_validity_triggers do |t|
      t.references :action_plan, null: false, foreign_key: true
      t.references :layer, null: false, foreign_key: true

      t.timestamps
    end

    add_index :action_plan_validity_triggers,
              %i[action_plan_id layer_id],
              unique: true,
              name: "index_action_plan_validity_triggers_on_plan_and_layer"
  end
end
