# frozen_string_literal: true

class FeaturePublicDisplayPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def index?
    @user.has_role? :admin
  end

  def new?
    edit?
  end

  def create?
    edit?
  end

  def show?
    index?
  end

  def edit?
    @user.has_role? :admin
  end

  def update?
    edit?
  end

  def destroy?
    edit?
  end

  def sort?
    edit?
  end
end
