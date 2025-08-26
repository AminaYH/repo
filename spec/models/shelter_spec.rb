# == Schema Information
#
# Table name: shelters
#
#  id                     :bigint           not null, primary key
#  accommodation_capacity :integer
#  accommodation_filling  :integer
#  comment                :text
#  facilities             :jsonb
#  food_reserve           :interval
#  hazard_limitation      :jsonb
#  location_type          :string           not null
#  meal_capacity          :integer
#  meal_filling           :integer
#  season_from_doy        :integer
#  season_to_doy          :integer
#  services               :jsonb
#  time_efficient         :interval
#  water_reserve          :interval
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  contact_id             :bigint
#  location_id            :bigint           not null
#  organisation_id        :bigint           not null
#
# Indexes
#
#  index_shelters_on_contact_id       (contact_id)
#  index_shelters_on_location         (location_type,location_id)
#  index_shelters_on_organisation_id  (organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (contact_id => contacts.id)
#  fk_rails_...  (organisation_id => organisations.id)
#
# spec/models/shelter_spec.rb
require "rails_helper"

RSpec.describe Shelter, type: :model do
  # let(:organisation) { create(:organisation) }
  # let(:contact) { create(:contact) }

  # # Stub for polymorphic location
  # before do
  #   stub_const('Location', Class.new(ActiveRecord::Base) do
  #     def label
  #       "Test location"
  #     end
  #   end)

  #   stub_const('OtherTypeLocation', Class.new(ActiveRecord::Base) do
  #     def label
  #       "Test other type of location"
  #     end
  #   end)
  # end

  # describe 'associations' do
  #   it { should belong_to(:organisation) }
  #   # it { should belong_to(:location).optional(false) }

  #   # it 'has correct polymorphic association' do
  #   #   shelter = build(:shelter, location: Location.new)
  #   #   expect(shelter.location).to be_a(Location)
  #   #   expect(shelter.location_type).to eq("Test location")
  #   # end
  # end

  # describe 'validations' do
  #   it { should validate_presence_of(:location_type) }
  #   it { should validate_presence_of(:organisation_id) }
  #   it { should validate_presence_of(:location_id) }

  #   # it 'validates inclusion of location_type' do
  #   #   shelter = build(:shelter, location_type: 'Location', location: Location.new)
  #   #   expect(shelter).to be_valid

  #   # end
  # end

  # describe 'default scope' do
  #   it 'orders by updated_at descending' do
  #     shelter1 = create(:shelter, updated_at: 1.day.ago)
  #     shelter2 = create(:shelter, updated_at: Time.current)

  #     expect(described_class.all.to_a).to eq([shelter2, shelter1])
  #   end
  # end

  # describe 'instance methods' do
  #   describe '#event_details' do
  #     it 'returns the location label' do
  #       shelter = build(:shelter, location: location)
  #       allow(location).to receive(:label).and_return('Test Location')

  #       expect(shelter.event_details).to eq('Test Location')
  #     end
  #   end
  # end

  # # describe 'polymorphic behavior' do
  # #   it 'accepts different location types' do
  # #     # Test with different location types if you have multiple
  # #     camp_location = Location.new # Assuming you have a Camp model
  # #     shelter = build(:shelter, location: camp_location)
  # #     expect(shelter).to be_valid

  # #     # If you have another location type:
  # #     building_location = OtherTypeLocation.new
  # #     shelter = build(:shelter, location: building_location)
  # #     expect(shelter).to be_valid
  # #   end
  # # end

  # describe 'factory' do
  #   it 'has a valid factory' do
  #     let(:shelter) { build(:shelter, organisation: organisation, location: location) }
  #     expect(shelter).to be_valid
  #   end
  # end
end
