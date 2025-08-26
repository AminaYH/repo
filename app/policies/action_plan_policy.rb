# frozen_string_literal: true

class ActionPlanPolicy < OrganisationUserPolicy
  class Scope < Scope
    # NOTE: Be explicit about which records you allow access to!
    def resolve
      scope.all
    end
  end


  def plan?
    index?
  end

  def templates?
    index?
  end

  def action_templates?
    index?
  end

  def by_scenario?
    index?
  end
end
