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
# spec/factories/resource_shares.rb
FactoryBot.define do
  factory :resource_share do
    association :source_organisation, factory: :organisation
    association :target_organisation, factory: :organisation, strategy: :build
    share_scope { :specific_resource }
    share_target { :specific_organisation }
    resource_type { 'Contact' } # or any other resource type you commonly use

  end
end
