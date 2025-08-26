# frozen_string_literal: true

class ConversationPolicy < OrganisationUserPolicy
  def index?
    @object.organisation.id == @user.organisation.id or @user.superadmin?
  end
end
