# frozen_string_literal: true

class ContactPolicy < OrganisationUserPolicy
  def search?
    index?
  end

  def batch?
    admin?
  end

  def touch?
    index?
  end
end
