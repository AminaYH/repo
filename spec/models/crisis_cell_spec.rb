# == Schema Information
#
# Table name: crisis_cells
#
#  id              :integer          not null, primary key
#  name            :string
#  color           :string
#  organisation_id :integer          not null
#  report_to_id    :integer
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_crisis_cells_on_organisation_id  (organisation_id)
#  index_crisis_cells_on_report_to_id     (report_to_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#  fk_rails_...  (report_to_id => crisis_cells.id)
#
# spec/models/crisis_cell_spec.rb
require "rails_helper"

RSpec.describe CrisisCell, type: :model do
  subject(:crisis_cell) { described_class.new organisation: }

  let(:organisation) { create :organisation }

  describe "associations" do
    it { expect(crisis_cell).to belong_to(:organisation) }
    it { expect(crisis_cell).to belong_to(:report_to).class_name("CrisisCell").optional }
    it { expect(crisis_cell).to have_many(:conversations).dependent(:nullify) }
  end

  describe "validations" do
    it { expect(crisis_cell).to validate_presence_of(:name) }
    it { expect(crisis_cell).to validate_uniqueness_of(:name).scoped_to(:organisation_id) }
  end

  describe "constants" do
    it "defines DEFAULT_CELLS" do
      expect(described_class::DEFAULT_CELLS).to be_an(Array)
      expect(described_class::DEFAULT_CELLS.first).to include(:name, :icon, :color)
    end
  end
end
