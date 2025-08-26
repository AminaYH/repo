# frozen_string_literal: true

module LayerFeatureHelper
  def create_imported_layer! attributes, feature_options = {}
    attributes.symbolize_keys!
    fail "Name required" if attributes[:name].blank?

    layer = Layer.new attributes
    layer.set_default_values_for_import
    layer.save validate: false
    create_layer_feature_class layer, feature_options
    layer
  end

  def create_layer_feature_class layer, options = {}
    create_class layer.feature_class_name, FeatureClass, options
  end

  def drop_layer_feature_class layer
    layer.feature_class.connection.execute "DROP TABLE IF EXISTS #{layer.feature_class.table_name}"
    Object.remove_const layer.feature_class.to_s.to_sym
  end

  def create_class name, _inherit, options = {}
    options[:belongs_to] ||= []
    options[:sql_attributes] ||= []
    klass = name
    unless Object.const_defined? klass
      c = Class.new(inherit { options[:belongs_to].each { |r| belongs_to r.to_sym } })
      Object.const_set klass, c
    end
    model = klass.constantize
    model.establish_connection(ActiveRecord::Base.connection_db_config).connection
    attributes = ["name        VARCHAR(20)", "id          SERIAL PRIMARY KEY", "layer_id    INTEGER"]
    attributes += options[:sql_attributes]
    options[:belongs_to].each { |belongs_to| attributes << "#{belongs_to}_id integer" }
    query = "CREATE TABLE IF NOT EXISTS #{model.table_name} (
      #{attributes.join ",\n"}
    );"
    execute_sql! query
    model
  end
end

RSpec.configure { |c| c.include LayerFeatureHelper }
