# frozen_string_literal: true

class ResultRegisteringPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def index?
    @user.has_role?(:result_registerer) || @user.has_role?(:admin)
  end

  def new?
    index?
  end

  def create?
    @user ? @user.has_role?(:admin) : true # Protected by API key
  end

  def show?
    index?
  end

  def edit?
    index?
  end

  def update?
    index?
  end

  def destroy?
    index?
  end
end
