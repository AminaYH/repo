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
require "rails_helper"

RSpec.describe LayerType, type: :model do
  describe "create" do
    it "refuses to create a layertype with a random name" do
      layer_type = build :layer_type, ignore_name_verif: false
      expect(layer_type.valid?).to be false
    end

    it "accepts names that come from LAYER_TYPES" do
      layer_type = build :layer_type, name: LAYER_TYPES.first
      expect(layer_type.valid?).to be true
    end
  end
end
