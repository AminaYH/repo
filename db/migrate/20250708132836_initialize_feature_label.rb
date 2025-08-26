class InitializeFeatureLabel < ActiveRecord::Migration[7.2]
  def up 
    Layer.imported.where.not(layer_type: LayerType.scenario).each do |l|
      l.features.create_column_if_not_exists "feature_label", "varchar"
      TegolaRefresher.perform_now l
    end
  end
end
