# frozen_string_literal: true

class LayerPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def initialize user, layer
    @layer = layer
    super
  end

  def index?
    @user.present?
  end

  def scenario?
    @user.present?
  end

  def potential?
    index?
  end

  def applyable?
    index?
  end

  def features?
    @user.present?
  end

  def features_filters?
    features?
  end

  def features_by_ids?
    index?
  end

  def search?
    index?
  end

  def adress?
    index?
  end

  def default?
    index?
  end

  def states?
    index? && Settings.v2
  end

  def update_status?
    index?
  end

  def delete_overridden_status?
    update_status?
  end

  def update_features?
    editable?
  end

  def dependency_features?
    index?
  end

  def edit_variables?
    @user.superadmin?
  end

  def definition?
    index?
  end

  def feature_class_definition?
    index?
  end

  def relations?
    index?
  end

  def associations?
    index?
  end

  def new?
    editable?
  end

  def icons?
    index?
  end

  def new_import?
    editable?
  end

  def export?
    editable?
  end

  def create?
    editable?
  end

  def show?
    @user.superadmin? ||
      @user.organisation.id == @layer.organisation.id ||
      @user.organisation.parent.id == @layer.organisation.id
  end

  def edit?
    editable?
  end

  def advanced_edit?
    edit?
  end

  def feature_groups?
    advanced_edit?
  end

  def update?
    editable?
  end

  def destroy?
    editable?
  end

  def imported?
    index?
  end

  def stakes?
    index?
  end

  def scenarios?
    index?
  end

  def create_scenario?
    editable?
  end

  def references?
    index?
  end

  def group_options?
    @user.present?
  end

  def filters?
    @user.present?
  end

  def progress?
    index?
  end

  def result_attributes?
    index?
  end

  def editable?
    (@user.has_role? :admin or @user.superadmin?) and show?
  end

  def sort?
    edit?
  end

  def feature_results_by_layer?
    index?
  end

  def icon?
    true
  end

  def weather?
    index?
  end

  def vigicrues?
    index?
  end

  def geometry?
    show?
  end

  def update_geometry?
    index?
  end

  def configuration?
    index?
  end

  def plans?
    index?
  end

  def results?
    index?
  end

  def update_results?
    editable?
  end

  def update_commercial?
    editable?
  end
end
