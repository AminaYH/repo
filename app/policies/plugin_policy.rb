# frozen_string_literal: true

class PluginPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def index?
    true
  end

  def public_routes?
    @user.present?
  end

  def private_routes?
    @user.has_role? :admin
  end
end
