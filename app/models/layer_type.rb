# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_types
#
#  id         :bigint           not null, primary key
#  name       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  is_default :boolean          default(FALSE)
#

##
# Represents a layer type. For now, can be one of :
# * Background (eg: OSM)
# * Static (ie no data can be modified)
# * Dynamic (ie dysfunctionnable / data is modifiable)
class LayerType < ApplicationRecord
  BACKGROUND = "background"
  STATIC = "static"
  DYNAMIC = "dynamic"
  PROVIDER = "provider"
  SCENARIO = "scenario"
  STAKE = "stake"
  ADRESS = "adress"

  attr_accessor :ignore_name_verif

  validates :name, presence: true, uniqueness: true, unless: :ignore_name_verif

  validate :name_in_enum, unless: :ignore_name_verif

  has_many :layers, dependent: :nullify

  def self.dynamic
    Rails.logger.silence Logger::INFO do
      where(name: DYNAMIC).first
    end
  end

  def self.background
    Rails.logger.silence Logger::INFO do
      find_by name: BACKGROUND
    end
  end

  def self.scenario
    Rails.logger.silence Logger::INFO do
      find_by name: SCENARIO
    end
  end

  def self.static
    Rails.logger.silence Logger::INFO do
      find_by name: STATIC
    end
  end

  def self.stake
    Rails.logger.silence Logger::INFO do
      find_by name: STAKE
    end
  end

  def self.adress
    Rails.logger.silence Logger::INFO do
      find_by name: ADRESS
    end
  end

  def self.provider
    Rails.logger.silence Logger::INFO do
      find_by name: PROVIDER
    end
  end

  def self.default
    Rails.logger.silence Logger::INFO do
      @@default ||= LayerType.find_by is_default: true
    end
  end

  def self.default
    @@default ||= LayerType.find_by is_default: true
  end

  def static?
    Rails.logger.silence Logger::INFO do
      name == STATIC
    end
  end

  def dynamic?
    Rails.logger.silence Logger::INFO do
      name == DYNAMIC
    end
  end

  def background?
    Rails.logger.silence Logger::INFO do
      name == BACKGROUND
    end
  end

  def provider?
    Rails.logger.silence Logger::INFO do
      name == PROVIDER
    end
  end

  def scenario?
    Rails.logger.silence Logger::INFO do
      name == SCENARIO
    end
  end

  def adress?
    Rails.logger.silence Logger::INFO do
      name == ADRESS
    end
  end

  def stake?
    Rails.logger.silence Logger::INFO do
      name == STAKE
    end
  end

  def name_in_enum
    errors.add :name, "is not valid" if LAYER_TYPES.exclude? name
  end
end
