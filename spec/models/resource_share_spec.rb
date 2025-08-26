# == Schema Information
#
# Table name: resource_shares
#
#  id                     :bigint           not null, primary key
#  resource_type          :string
#  share_scope            :string           not null
#  share_target           :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  resource_id            :bigint
#  source_organisation_id :bigint           not null
#  target_organisation_id :bigint
#
# Indexes
#
#  index_resource_shares_on_resource                (resource_type,resource_id)
#  index_resource_shares_on_resource_and_target     (resource_type,resource_id,target_organisation_id)
#  index_resource_shares_on_scope_and_target        (share_scope,share_target)
#  index_resource_shares_on_source_organisation_id  (source_organisation_id)
#  index_resource_shares_on_source_scope_and_type   (source_organisation_id,share_scope,resource_type)
#  index_resource_shares_on_target_organisation_id  (target_organisation_id)
#  index_resource_shares_on_type_and_target         (resource_type,target_organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (source_organisation_id => organisations.id)
#  fk_rails_...  (target_organisation_id => organisations.id)
#
# spec/models/resource_share_spec.rb
require 'rails_helper'

RSpec.describe ResourceShare, type: :model do
  let(:parent_org) { create(:organisation) }
  let(:child_org1) { create(:organisation, parent: parent_org) }
  let(:child_org2) { create(:organisation, parent: parent_org) }
  let(:contact) { create(:contact, organisation: parent_org) }
  let(:document) { create(:document, organisation: parent_org) }

  describe 'validations' do
    it { should belong_to(:source_organisation).class_name('Organisation') }
    it { should belong_to(:target_organisation).class_name('Organisation').optional }
    it { should validate_presence_of(:source_organisation) }
    it { should validate_presence_of(:share_scope) }
    it { should validate_presence_of(:share_target) }
  end

  describe 'scopes' do
    describe '.for_resource_type' do
      it 'filters by resource type' do
        create(:resource_share, resource: contact, share_target: :all_siblings)
        create(:resource_share, resource: document, share_target: :parent_only)

        expect(described_class.for_resource_type('Contact').count).to eq(1)
        expect(described_class.for_resource_type('Document').count).to eq(1)
      end
    end

    describe '.shared_with' do
      before do
        parent_org
        child_org1
        child_org2
        contact
      end
      it 'filters by target organisation' do
        share1 = create(:resource_share, resource: contact, source_organisation: contact.organisation, target_organisation: child_org1)
        create(:resource_share, resource: document, source_organisation: contact.organisation, target_organisation: child_org2)

        expect(described_class.shared_with(child_org1)).to contain_exactly(share1)
      end
    end
  end

  describe 'sharing functionality' do
    context 'when sharing with all siblings' do
      let!(:share) do
        create(:resource_share,
               resource: contact,
               source_organisation: parent_org,
               share_target: :all_siblings)
      end

      it 'is accessible to all child organisations' do
        expect(child_org1.shared_resources('Contact')).to include(share)
        expect(child_org2.shared_resources('Contact')).to include(share)
      end
    end

    context 'when sharing with specific organisation' do
      let!(:share) do
        create(:resource_share,
               resource: contact,
               source_organisation: parent_org,
               target_organisation: child_org1,
               share_target: :specific_organisation)
      end

      it 'is only accessible to the target organisation' do
        expect(child_org1.shared_resources('Contact')).to include(share)
        expect(child_org2.shared_resources('Contact')).not_to include(share)
      end
    end

    context 'when sharing with parent only' do
      let!(:share) do
        create(:resource_share,
               resource: contact,
               source_organisation: child_org1,
               target_organisation: parent_org,
               share_target: :parent_only)
      end

      it 'is only accessible to the parent organisation' do
        expect(parent_org.shared_resources('Contact')).to include(share)
        expect(child_org2.shared_resources('Contact')).not_to include(share)
      end
    end
  end

  describe 'resource access' do
    let!(:contact_share) do
      create(:resource_share,
             resource: contact,
             source_organisation: parent_org,
             share_target: :all_siblings)
    end

    let!(:document_share) do
      create(:resource_share,
             resource: document,
             source_organisation: parent_org,
             target_organisation: child_org1,
             share_target: :specific_organisation)
    end

    it 'returns the correct resources for each organisation' do
      expect(child_org1.resources_shared_with_me('Contact')).to include(contact)
      expect(child_org1.resources_shared_with_me('Document')).to include(document)
      expect(child_org2.resources_shared_with_me('Contact')).to include(contact)
      expect(child_org2.resources_shared_with_me('Document')).not_to include(document)
    end

    it 'returns all shared resources when no type is specified' do
      expect(child_org1.resources_shared_with_me).to include(contact, document)
      expect(child_org2.resources_shared_with_me).to include(contact)
    end
  end
end
