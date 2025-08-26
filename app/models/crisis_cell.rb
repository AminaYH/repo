# frozen_string_literal: true
# == Schema Information
#
# Table name: crisis_cells
#
#  id              :integer          not null, primary key
#  name            :string
#  color           :string
#  organisation_id :integer          not null
#  report_to_id    :integer
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_crisis_cells_on_organisation_id  (organisation_id)
#  index_crisis_cells_on_report_to_id     (report_to_id)
#

class CrisisCell < ApplicationRecord
  include IconUploadable

  DEFAULT_CELLS = [
    {name: "Commandement de crise", icon: "chalkboard-teacher", color: "#8d5740"},
    {name: "Anticipation", icon: "lightbulb", color: "#9eb966"},
    {name: "Communication", icon: "mail-bulk", color: "#457389"},
    {name: "Sécurité", icon: "user-shield", color: "#5b9aa8"},
    {name: "Hébergement", icon: "house-user", color: "#c19b58"},
    {name: "Technique", icon: "tools", color: "#c19b58"}
  ].freeze

  belongs_to :organisation
  belongs_to :report_to, class_name: "CrisisCell", optional: true

  has_many :conversations, dependent: :nullify
  has_many :crisis_cells_users, dependent: :destroy
  has_many :users, through: :crisis_cells_users, source: :user

  validates :name, presence: true, uniqueness: {scope: [:organisation_id]}
end
