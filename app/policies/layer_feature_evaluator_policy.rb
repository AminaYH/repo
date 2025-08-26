# frozen_string_literal: true

class LayerFeatureEvaluatorPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def evaluators?
    @user.admin?
  end

  def index?
    @user.admin?
  end

  def results?
    index?
  end

  def manage_disk_usage?
    @user.superadmin?
  end
end
