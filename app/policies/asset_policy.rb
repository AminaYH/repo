# frozen_string_literal: true

class AssetPolicy < OrganisationUserPolicy
  def search?
    index?
  end

  def asset_types?
    index?
  end

  def locations?
    index?
  end

  def batch?
    admin?
  end

  def touch?
    index?
  end
end
