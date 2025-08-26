# frozen_string_literal: true

class CrisisCellPolicy < OrganisationUserPolicy
  def icon?
    show?
  end
end
