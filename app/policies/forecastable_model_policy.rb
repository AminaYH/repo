# frozen_string_literal: true

class ForecastableModelPolicy < OrganisationUserPolicy
  class Scope < Scope
    def resolve
      scope.all
    end
  end

  def show?
    super || @object.organisation == @user.organisation.parent
  end

  def evaluators?
    show?
  end

  def editor?
    show?
  end

  def available?
    index?
  end

  def evaluations?
    show?
  end

  def purge?
    @user.superadmin?
  end

  def default?
    show?
  end

  def latest?
    show?
  end

  def copy?
    create?
  end
end
