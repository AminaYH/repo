# frozen_string_literal: true

# @description: Role policy. Only admins can manage roles
class RolePolicy < ApplicationPolicy
  # @description Checks if the user can manage roles
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def initialize user, role
    @role = role
    super
  end

  def index?
    @user.has_role? :keyros
  end

  def update?
    @user.has_role? :admin
  end
end
