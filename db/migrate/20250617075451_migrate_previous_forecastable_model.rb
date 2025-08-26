class MigratePreviousForecastableModel < ActiveRecord::Migration[7.2]
  def up
    ForecastableModel.all.find_each do |model|
      model.update unit: "cm" if model.name == "Crue"

      next if model.organisation.models.count > 1

      model.organisation.scenario.update forecastable_model_id: model.id
    end
  end
end
