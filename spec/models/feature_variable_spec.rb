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
require "rails_helper"
