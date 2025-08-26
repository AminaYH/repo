# frozen_string_literal: true

class UserPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      if @user.has_role? :keyros
        scope.all
      else
        scope.visible
      end
    end
  end

  def initialize user, selected_user
    @selected_user = selected_user
    super
  end

  def administrable_user?
    @user.has_role?(:keyros) ||
      (@user.has_role?(:admin) && @selected_user.organisation == @user.organisation) ||
      (@user.has_role?(:owner) && @selected_user.organisation.parent == @user.organisation)
  end

  # Determines if the user can edit the password of the selected user.
  #
  # @return [Boolean] True if the user can edit the password, false otherwise.
  def edit_password?
    return true if me?
    return false unless Settings.mailer_disabled

    administrable_user? && @selected_user.encrypted_password.blank?
  end

  def destroyable_user?
    administrable_user? && !me?
  end

  def editable_user?
    me? || administrable_user?
  end

  def me?
    @selected_user == @user
  end

  def api_editable_account?
    (@user.has_role?(:keyros) || @user.has_role?(:admin)) && @selected_user.api_only?
  end

  def index?
    @user.has_role?(:keyros)
  end

  def generate_token?
    @user.has_role?(:keyros) && (me? || api_editable_account?)
  end

  def delete_token?
    me? || api_editable_account?
  end

  def new?
    administrable_user?
  end

  def create?
    new?
  end

  def show?
    me? || administrable_user?
  end

  def edit?
    show?
  end

  def update?
    show?
  end

  def destroy?
    administrable_user?
  end
end
