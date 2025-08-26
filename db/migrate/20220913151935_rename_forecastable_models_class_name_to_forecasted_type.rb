# frozen_string_literal: true

class RenameForecastableModelsClassNameToForecastedType < ActiveRecord::Migration[6.0]
  def up
    rename_column :forecastable_models, :class_name, :forecasted_type
    change_column_null :forecastable_models, :forecasted_type, true
  end

  def down
    ForecastableModel.where(forecasted_type: nil).update_all(forecasted_type: "import")
    rename_column :forecastable_models, :forecasted_type, :class_name
    change_column_null :forecastable_models, :class_name, false
  end
end
