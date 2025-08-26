class DocumentPolicy < OrganisationUserPolicy
  def update_path?
    update?
  end

  def search?
    index?
  end
end
