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
class ResourceShare < ApplicationRecord
  belongs_to :source_organisation, class_name: "Organisation"
  belongs_to :target_organisation, class_name: "Organisation", optional: true
  belongs_to :resource, polymorphic: true, optional: true

  enum :share_scope, {all_resources: "all_resources", specific_resource: "specific_resource"}, prefix: true

  enum :share_target,
       {
         parent_only: "parent_only",
         all_siblings: "all_siblings",
         specific_organisation: "specific_organisation"
       },
       prefix: true

  scope :for_resource_type, -> type { where(resource_type: type.to_s) }
  scope :shared_with, -> org { where(target_organisation: org) }
  scope :shared_by, -> org { where(source_organisation: org) }

  before_validation :sanitize_target_on_target_mode
  validates :source_organisation, presence: true
  validates :share_scope, presence: true
  validates :share_target, presence: true

  validate :validate_sharing_relationship

  private

  def sanitize_target_on_target_mode
    self.target_organisation = source_organisation.parent if source_organisation && share_target == "parent_only"
    self.target_organisation = nil if share_target == "all_siblings"
  end

  def validate_sharing_relationship
    case share_target
      when "parent_only"
        validate_parent_share
      when "specific_organisation"
        validate_specific_organisation_share
    end
  end

  def validate_parent_share
    return unless source_organisation

    return if target_organisation == source_organisation.parent

    errors.add :base, :invalid_parent_share
  end

  def validate_specific_organisation_share
    return if valid_share_target?

    errors.add :base, :invalid_specific_share
  end

  def valid_share_target?
    return false unless source_organisation

    target_organisation == source_organisation.parent ||
      target_organisation.parent == source_organisation ||
      target_organisation.parent == source_organisation.parent
  end
end
