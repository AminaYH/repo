# frozen_string_literal: true

class NilClassPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      fail Pundit::NotDefinedError, "Cannot scope NilClass"
    end
  end

  def latest?
    true
  end

  def show?
    false # Nobody can see nothing
  end
end
