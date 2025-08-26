# frozen_string_literal: true

class AddFixedValueToRequirements < ActiveRecord::Migration[6.0]
  def change
    add_column :requirements, :compared_value, :string
  end
end
