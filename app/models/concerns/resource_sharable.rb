# app/models/concerns/resource_sharing.rb
module ResourceSharable
  extend ActiveSupport::Concern

  included do
    has_many :resource_shares, as: :resource, dependent: :destroy
  end

  class_methods do
    # Share all resources of this type with target(s)
    def share_all_with(source_organisation, target_organisation: nil, share_target: :parent_only)
      raise ArgumentError, :target_organisation_must_be_specified unless share_target==:all_siblings || target_organisation
      
      create_share_record(source_organisation, share_target, target_organisation:)
    end

    private

    def create_share_record(source_organisation, share_target, target_organisation: nil)
      ResourceShare.create!(
        resource_type: name,
        source_organisation:,
        target_organisation:,
        share_scope: :all_resources,
        share_target: 
      )
    end
  end

  # Share a specific resource
  def share_with(target_organisation, share_target: :specific_organisation)
    raise ArgumentError unless organisation.siblings.include? target_organisation
    ResourceShare.create!(
      source_organisation: organisation,
      target_organisation: target_organisation,
      resource: self,
      share_scope: :specific_resource,
      share_target: share_target
    )
  end

  # Check if shared with organisation
  def shared_with?(organisation)
    organisation.shared_resources(self.class.name).where(resource_id: id).exists?
  end

  # Check if all resources of this type are shared with organisation
  def self.all_shared_with?(source_organisation, target_organisation)
    ResourceShare.exists?(
      source_organisation: source_organisation,
      target_organisation: target_organisation,
      resource: nil,
      share_scope: :all_resources
    )
  end
end
