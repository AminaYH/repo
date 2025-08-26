# frozen_string_literal: true

class VariableForecastPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def readable?
    @user.present?
  end

  def editable?
    @user.has_role? :admin
  end

  def index?
    editable?
  end

  def available_variables?
    editable?
  end

  def alternatives?
    index?
  end

  def feature_variables?
    available_variables?
  end

  def forecast_alternatives?
    editable?
  end

  def default?
    editable?
  end

  def new?
    editable?
  end

  def create?
    editable?
  end

  def show?
    editable?
  end

  def edit?
    editable?
  end

  def update?
    editable?
  end

  def destroy?
    editable?
  end
end
