# frozen_string_literal: true

class ShelterPolicy < OrganisationUserPolicy
  def touch?
    index?
  end
end
