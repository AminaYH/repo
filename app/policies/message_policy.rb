# frozen_string_literal: true

class MessagePolicy < OrganisationUserPolicy
  def update?
    @object.user == @user or @user.superadmin?
  end

  def destroy?
    update?
  end
end
