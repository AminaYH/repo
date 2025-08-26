# frozen_string_literal: true

class FeatureThreatPolicy < OrganisationUserPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def pics?
    index?
  end
end
