# spec/models/concerns/resource_shareable_spec.rb
require 'rails_helper'

RSpec.describe ResourceSharable, type: :concern do
  let(:parent_org) { create(:organisation) }
  let(:child_org1) { create(:organisation, parent: parent_org) }
  let(:child_org2) { create(:organisation, parent: parent_org) }
  let(:resource) { build(:contact, organisation: parent_org) }

  before do
    # Include the concern in the test class
    stub_const('TestResource', Class.new(ActiveRecord::Base) do
      include ResourceSharable
      belongs_to :organisation
    end)
  end

  describe 'instance methods' do
    describe '#share_with' do
      it 'creates a resource share record' do
        expect {
          resource.share_with(child_org1)
        }.to change(ResourceShare, :count).by(1)
      end

      it 'sets the correct attributes' do
        resource.share_with(child_org1)
        share = ResourceShare.last

        expect(share.resource).to eq(resource)
        expect(share.source_organisation).to eq(parent_org)
        expect(share.target_organisation).to eq(child_org1)
        expect(share.share_scope).to eq('specific_resource')
        expect(share.share_target).to eq('specific_organisation')
      end

      context 'with custom share_target' do
        it 'respects the share_target option' do
          resource.share_with(child_org1, share_target: :specific_organisation)
          expect(ResourceShare.last.share_target).to eq('specific_organisation')
        end
      end
    end

    describe '#shared_with?' do
      before do
        resource.save!
        resource.share_with(child_org1)
      end

      it 'returns true when shared with the organisation' do
        expect(resource.shared_with?(child_org1)).to be true
      end

      it 'returns false when not shared with the organisation' do
        expect(resource.shared_with?(child_org2)).to be false
      end

      context 'when shared from parent via siblings' do
        before do
          child_org1
          child_org2
          ResourceShare.create!(
            resource: resource,
            source_organisation: parent_org,
            share_target: :all_siblings,
            share_scope: :all_resources
          )
        end

        it 'returns true for sibling organisations' do
          expect(resource.shared_with?(child_org1)).to be true
          expect(resource.shared_with?(child_org2)).to be true
        end
      end


      context 'when shared from child via siblings' do
        before do
          ResourceShare.create!(
            resource: resource,
            source_organisation: child_org1,
            share_target: :all_siblings,
            share_scope: :all_resources
          )
        end

        it 'returns true for sibling organisations' do
          expect(resource.shared_with?(parent_org)).to be true
          expect(resource.shared_with?(child_org2)).to be true
        end
      end
    end
  end

  describe 'class methods' do
    describe '.share_all_with' do
      let(:resources) { create_list(:contact, 3, organisation: parent_org) }

      before do
        stub_const('Contact', Class.new(TestResource) do
          def self.name; 'Contact'; end
        end)
      end

      it 'creates a share record for all resources of the type' do
        expect {
          Contact.share_all_with(parent_org, share_target: :all_siblings)
        }.to change(ResourceShare, :count).by(1)
      end

      it 'sets the correct attributes for all resources sharing' do
        Contact.share_all_with(parent_org, share_target: :all_siblings)
        share = ResourceShare.last

        expect(share.resource_type).to eq('Contact')
        expect(share.resource_id).to be_nil
        expect(share.source_organisation).to eq(parent_org)
        expect(share.share_target).to eq('all_siblings')
        expect(share.share_scope).to eq('all_resources')
      end

      context 'with specific target organisation' do
        it 'creates a share record for the specific target' do
          Contact.share_all_with(parent_org,
                               target_organisation: child_org1,
                               share_target: :specific_organisation)

          share = ResourceShare.last
          expect(share.target_organisation).to eq(child_org1)
          expect(share.share_target).to eq('specific_organisation')
        end
      end
    end
  end
end
