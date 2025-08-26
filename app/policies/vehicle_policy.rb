# frozen_string_literal: true

class VehiclePolicy < OrganisationUserPolicy
  def touch?
    index?
  end

  def destination?
    index? || @user.organisation.id == @organisation.id
  end
end
