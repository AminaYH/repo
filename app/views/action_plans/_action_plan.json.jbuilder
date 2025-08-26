# frozen_string_literal: true

# json.ignore_nil!
json.key_format! camelize: :lower
json.extract! action_plan,
              :id,
              :name,
              :comment,
              :cost,
              :cost_unit,
              :hazard_limitation,
              :reputation_impact,
              :stakes_relation

json.extract! action_plan, :staff, :skills, :assets

unless summary
  json.set! "actions", action_plan.actions.each_with_index.to_a do |(action, index)|
    json.partial! "action_plans/action", locals: {action:}
    json.index index
  end
end
json.implementation_time time_spent_in_words(action_plan.implementation_time)
json.validity_time time_spent_in_words(action_plan.validity_time)
json.implementation_time_sec action_plan.implementation_time
json.validity_time_sec action_plan.validity_time

json.impacted_features action_plan.impacted_features if @show_features
json.triggers action_plan.triggers do |layer|
  json.extract! layer, :id, :name
end
json.validity_triggers action_plan.validity_triggers do |layer|
  json.extract! layer, :id, :name
end
json.organisation_id action_plan.organisation.id if current_user.superadmin?
json.comment_plain action_plan.comment_plain
