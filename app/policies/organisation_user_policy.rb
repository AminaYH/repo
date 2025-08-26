# frozen_string_literal: true

class OrganisationUserPolicy < ApplicationPolicy
  class Scope < Scope
    # NOTE: Be explicit about which records you allow access to!
    def resolve
      scope.all
    end
  end

  def initialize user, object
    @object = object
    object.created_by = user if eventable? object
    super
  end

  def eventable? object
    object.created_by
    true
  rescue StandardError
    false
  end

  def index?
    true
  end

  def show?
    @object.organisation == @user.organisation or @user.superadmin?
  end

  def admin?
    @user.has_role? :editor or @user.superadmin?
  end

  def new?
    admin?
  end

  def create?
    admin?
  end

  def edit?
    show? and new?
  end

  def update?
    edit?
  end

  def destroy?
    edit?
  end
end
