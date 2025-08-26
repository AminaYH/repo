# frozen_string_literal: true

LAYER_TYPES = %w[background static dynamic provider scenario stake adress].freeze unless defined? LAYER_TYPES

# Load the Rails application.
require_relative "application"

# Initialize the Rails application.
Rails.application.initialize!

ActiveRecord::SchemaDumper.ignore_tables = ["spatial_ref_sys"]
