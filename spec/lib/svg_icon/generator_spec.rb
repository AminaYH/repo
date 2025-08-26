# frozen_string_literal: true

require "rails_helper"
require "svg_icon"
require "svg_icon/generator"

RSpec.describe SvgIcon::Generator, type: :lib do
  let(:layer_style) { create :layer_style, layer_id: create(:layer).id }
  let(:layer) { layer_style.layer }
  let(:generator) { described_class.new layer_style }

  describe "#generate!" do
    context "when layer has no icon on map (ie: MULITILINESTRING)" do
      before { allow(generator).to receive(:icons_on_map?).and_return false }

      it "returns nil" do
        expect(generator.generate!).nil?
      end

      it "does not call #write_colored_icon!" do
        allow(generator).to receive(:write_colored_icon!)
        generator.generate!
        expect(generator).not_to have_received(:write_colored_icon!)
      end
    end

    context "when layer has icons on map (ie: MULITIPOINTSTRING)" do
      before { allow(generator).to receive(:icons_on_map?).and_return true }

      context "when layer is static" do
        before { layer.update layer_type: create(:static_layer_type) }

        it "create default icon" do
          allow(generator).to receive(:write_colored_icon!)
          generator.generate!
          expect(generator).to have_received(:write_colored_icon!)
        end
      end
    end
  end
end
