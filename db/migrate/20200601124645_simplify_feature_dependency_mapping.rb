# frozen_string_literal: true

class SimplifyFeatureDependencyMapping < ActiveRecord::Migration[6.0]
  def change
    %I[feature_attribute dependency_attribute].each do |column|
      add_column :feature_dependency_configs, column, :string
    end
  end
end
