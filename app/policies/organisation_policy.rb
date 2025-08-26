# frozen_string_literal: true

# @description: Organisation policy. Only admins can manage organisations
class OrganisationPolicy < ApplicationPolicy
  # @description Checks if the user can manage organisations
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def initialize user, organisation
    @organisation = organisation
    super
  end

  def index?
    @user.has_role? :keyros
  end

  def update?
    new?
  end

  def new?
    @user.superadmin? || (@user.has_role?(:owner) && @user.organisation.id == @organisation.parent_id)
  end

  def create?
    new?
  end

  def edit?
    new?
  end

  def destroy?
    new?
  end

  def upload?
    @user.has_role? :admin
  end

  def upload_for_organisation?
    index? || @user.organisation.id == @organisation.id
  end

  def settings?
    @user.superadmin? || (@user.has_role?(:owner) && @user.organisation.id == @organisation.id)
  end

  def update_settings?
    settings?
  end

  def children?
    settings?
  end

  def child?
    settings?
  end

  def crisis_cells?
    @user.superadmin? || (@user.has_role?(:admin) && @user.organisation.id == @organisation.id)
  end

  def users_list?
    new? || crisis_cells?
  end

  def routes?
    @user.superadmin?
  end

  def stop_demo?
    @user.superadmin?
  end

  def start_demo?
    @user.superadmin?
  end
end
