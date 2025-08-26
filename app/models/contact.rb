# frozen_string_literal: true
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

class Contact < ApplicationRecord
  include Eventable
  include ResourceSharable
  include EncryptedFieldBehavior

  belongs_to :organisation
  has_many :feature_configuration_contacts, dependent: :destroy
  # validates :phone, phone: {allow_blank: true}
  # validates :alt_phone, phone: {allow_blank: true}
  validates :email, format: {with: URI::MailTo::EMAIL_REGEXP, allow_blank: true}

  encrypts :phone
  encrypts :alt_phone
  encrypts :email

  default_scope { order updated_at: :desc }

  def as_text
    txt = "#{first_name} #{last_name}"
    txt += " (#{title})" if title.present?
    txt
  end

  def organisational_form organisation, superadmin = true
    unless self.organisation == organisation || self.organisation == organisation.parent || self.organisation.parent == organisation || superadmin
      return
    end

    {
      id:,
      firstName: first_name,
      lastName: last_name,
      title:,
      editable: self.organisation == organisation || superadmin
    }
  end

  private

  def provide_key
    organisation.encryption_key
  end

  def event_details
    as_text
  end
end
