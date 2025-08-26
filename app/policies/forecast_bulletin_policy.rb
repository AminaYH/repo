# frozen_string_literal: true

class ForecastBulletinPolicy < OrganisationUserPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def default?
    index?
  end

  def alternatives?
    index?
  end

  def latest?
    index?
  end

  def last_completed?
    index?
  end

  def results
    admin?
  end

  def feature_results?
    index?
  end

  def feature_results_by_layer?
    index?
  end

  def feature_results_by_map?
    index?
  end

  def feature_results_by_map_and_day?
    index?
  end

  def latest_many?
    index?
  end

  def evaluations?
    admin?
  end

  def dates?
    index?
  end

  def copy?
    create?
  end
end
