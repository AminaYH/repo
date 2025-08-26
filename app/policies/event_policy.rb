# frozen_string_literal: true

class EventPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def initialize user, object
    @object = object
    super
  end

  def types?
    true
  end

  def checklist?
    @user.has_role? :admin or @user.superadmin?
  end
end
