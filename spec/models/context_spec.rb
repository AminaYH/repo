# == Schema Information
#
# Table name: contexts
#
#  id              :integer          not null, primary key
#  title           :string
#  context_type    :string
#  start_date      :date
#  end_date        :date
#  organisation_id :integer          not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_contexts_on_organisation_id  (organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#
# spec/models/context_spec.rb
require "rails_helper"

RSpec.describe Context, type: :model do
  subject(:context) { described_class.new organisation: }

  let(:organisation) { create :organisation }

  describe "associations" do
    it { expect(context).to belong_to(:organisation) }
    it { expect(context).to have_many(:conversations).dependent(:nullify) }
  end

  describe "methods" do
    describe "#event_details" do
      it "returns the title" do
        context = build :context, title: "Test Context"
        expect(context.event_details).to eq("Test Context")
      end
    end
  end
end
