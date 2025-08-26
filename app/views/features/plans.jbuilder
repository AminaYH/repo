# frozen_string_literal: true

json.array! @feature.configuration.action_plans_attributes(@layer.organisation),
            partial: "action_plans/action_plan",
            as: :action_plan,
            locals: {summary: true}
