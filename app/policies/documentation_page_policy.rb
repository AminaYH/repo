# frozen_string_literal: true

class DocumentationPagePolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def initialize user, page
    @page = page
    super
  end

  def index?
    @user.has_role? :keyros
  end

  def new?
    index?
  end

  def dependency_features?
    index?
  end

  def create?
    index?
  end

  def show?
    @user.roles.any? { |role| @page.roles.include? role.name }
  end

  def page_list?
    @page.all? do |page|
      roles_needed = page.roles
      @user.roles.any? { |role| roles_needed.include? role.name }
    end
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
