# == Schema Information
#
# Table name: contacts
#
#  id              :integer          not null, primary key
#  title           :string
#  first_name      :string
#  last_name       :string
#  phone           :string
#  alt_phone       :string
#  email           :string
#  tags            :jsonb
#  organisation_id :integer          not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_contacts_on_organisation_id  (organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#
# spec/models/contact_spec.rb
require 'rails_helper'

RSpec.describe Contact, type: :model do
  # describe "encryption" do
  #   it "encrypts sensitive fields" do
  #     contact = create(:contact)

  #     expect(contact.phone).to be_present
  #     expect(contact.alt_phone).to be_present
  #     expect(contact.email).to be_present

  #     it { should encrypt(:phone) }
  #     it { should encrypt(:alt_phone) }
  #     it { should encrypt(:email) }
  #   end
  # end

  let(:parent_org) { create(:organisation) }
  let(:child_org) { create(:organisation, parent: parent_org) }
  let(:sibling_org) { create(:organisation, parent: parent_org) }
  let(:contact) { create(:contact, organisation: parent_org) }

  describe 'resource sharing' do
    it 'allows sharing with child organisation' do
      expect { contact.share_with(child_org) }.to change { ResourceShare.count }.by(1)
    end

    it 'allows sharing with parent organisation' do
      child_contact = create(:contact, organisation: child_org)
      expect { child_contact.share_with(parent_org) }.to change { ResourceShare.count }.by(1)
    end

    it 'allows sharing with sibling organisation' do
      expect { contact.share_with(sibling_org) }.to change { ResourceShare.count }.by(1)
    end

    it 'prevents sharing with unrelated organisation' do
      unrelated_org = create(:organisation)
      expect { contact.share_with(unrelated_org) }.to raise_error(ArgumentError)
    end

    it 'prevents sharing with self' do
      expect { contact.share_with(parent_org) }.to raise_error(ArgumentError)
    end

    it 'tracks shared organisations' do
      contact.share_with(child_org)
      expect(contact.shared_with?(child_org)).to be true
    end

    it 'removes sharing' do
      contact.share_with(child_org)
      expect { contact.resource_shares.where(target_organisation: child_org).destroy_all }.to change { ResourceShare.count }.by(-1)
      expect(contact.shared_with?(child_org)).to be false
    end
  end
end
