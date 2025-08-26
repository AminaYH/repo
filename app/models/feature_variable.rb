# frozen_string_literal: true

# == Schema Information
#
# Table name: feature_variables
#
#  id            :bigint           not null, primary key
#  name          :string           not null
#  variable_type :string           default("number"), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  layer_id      :bigint           not null
#
# Indexes
#
#  index_feature_variables_on_layer_id  (layer_id)
#
# Foreign Keys
#
#  fk_rails_...  (layer_id => layers.id)
#

##
# Represents a feature *variable* that may be updated by a forecast or by a user.
class FeatureVariable < ApplicationRecord
  VARIABLE_TYPES = %w[boolean number string].freeze
  belongs_to :layer

  has_many :requirements, foreign_key: :dependency_variable_id, dependent: :destroy
  has_one :layer_feature_evaluator, inverse_of: :feature_variable, dependent: :nullify

  validates :name, presence: true, uniqueness: {scope: [:layer_id]}
  validates :layer_id, presence: true, uniqueness: {scope: [:name]}
  validates :variable_type, presence: true, inclusion: {in: VARIABLE_TYPES}
  # validates :layer_feature_evaluator, presence: true

  delegate :evaluate_features!, to: :layer_feature_evaluator
  accepts_nested_attributes_for :layer_feature_evaluator, allow_destroy: true

  before_destroy { LayerFeatureEvaluator.where(feature_variable_id: id).destroy_all }

  # Human readable identifier
  def to_s
    "#{layer.name}: #{name}"
  end

  def boolean?
    variable_type == "boolean"
  end

  def available_evaluators
    LayerFeatureEvaluator::AVAILABLE
  end
end
