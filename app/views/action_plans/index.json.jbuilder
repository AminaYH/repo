# frozen_string_literal: true

json.array! @action_plans, partial: "action_plans/action_plan", as: :action_plan, locals: {summary: true}
