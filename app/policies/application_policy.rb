# frozen_string_literal: true

class ApplicationPolicy
  def initialize user, record
    fail Pundit::NotAuthorizedError, "must be logged in" unless user

    @user   = user
    @record = record
  end

  def index?
    @user.has_role? :admin
  end

  def new?
    index?
  end

  def create?
    index?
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

  def route_not_found?
    true
  end

  class Scope
    attr_reader :user, :scope

    def initialize user, scope
      fail Pundit::NotAuthorizedError, "must be logged in" unless user

      @user = user
      @scope = scope
    end
  end
end
