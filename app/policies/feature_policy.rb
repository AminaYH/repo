# frozen_string_literal: true

class FeaturePolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def initialize user, object
    @object = object
    super
  end

  def admin?
    @user.has_role? :admin or @user.superadmin?
  end

  def index?
    true
  end

  def show?
    @user.superadmin? ||
      @object.organisation.id == @user.organisation.id ||
      @object.organisation.id == @user.organisation.parent.id
  end

  def result_attributes?
    index?
  end

  def default?
    index?
  end

  def edit?
    show? and admin?
  end

  def update?
    show? and admin?
  end

  def configuration?
    show?
  end

  def plans?
    show?
  end

  def search?
    @user.present?
  end

  def adress?
    @user.present?
  end

  def edit_bulk?
    Layer.where(id: @object).distinct.pluck(:organisation_id).all?(@user.organisation_id) or @user.superadmin?
  end

  def update_bulk?
    edit_bulk?
  end

  def action_plans_bulk?
    edit_bulk?
  end

  def destroy?
    edit?
  end

  def references?
    @user.present?
  end
end
