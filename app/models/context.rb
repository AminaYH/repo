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

class Context < ApplicationRecord
  include Eventable
  belongs_to :organisation

  has_many :conversations, dependent: :nullify

  def event_details
    title
  end
end
