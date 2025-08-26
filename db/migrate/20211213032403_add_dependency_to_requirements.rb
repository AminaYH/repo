# frozen_string_literal: true

class AddDependencyToRequirements < ActiveRecord::Migration[6.0]
  def change
    add_reference :requirements, :dependency, polymorphic: true # , null: false
  end
end
