# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_style_rules
#
#  id              :bigint           not null, primary key
#  filters         :jsonb
#  name            :string           not null
#  style           :jsonb
#  symbolizer_args :jsonb
#  time_field      :jsonb
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  layer_style_id  :bigint           not null
#
# Indexes
#
#  index_layer_style_rules_on_layer_style_id  (layer_style_id)
#
# Foreign Keys
#
#  fk_rails_...  (layer_style_id => layer_styles.id)
#
require "rails_helper"

RSpec.describe LayerStyleRule, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
