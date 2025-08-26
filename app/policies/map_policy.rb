# frozen_string_literal: true

class MapPolicy < OrganisationUserPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def default?
    index?
  end

  def example?
    index?
  end

  def organisation?
    index?
  end

  def legend?
    show?
  end

  def stations?
    show?
  end

  def feature_results_by_map?
    index?
  end

  def feature_results_by_map_and_day?
    index?
  end

  def public?
    edit?
  end

  def show_public?
    edit?
  end

  def create_public?
    edit?
  end

  def edit_public?
    edit?
  end

  def route
    index?
  end
end
