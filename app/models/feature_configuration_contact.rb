# frozen_string_literal: true
# == Schema Information
#
# Table name: feature_configuration_contacts
#
#  id                       :integer          not null, primary key
#  contact_id               :integer          not null
#  feature_configuration_id :integer          not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#
# Indexes
#
#  idx_on_feature_configuration_id_fa0d8e7780          (feature_configuration_id)
#  index_feature_configuration_contacts_on_contact_id  (contact_id)
#

class FeatureConfigurationContact < ApplicationRecord
  belongs_to :feature_configuration
  belongs_to :contact
end
