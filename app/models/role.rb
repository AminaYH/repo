# frozen_string_literal: true
# == Schema Information
#
# Table name: roles
#
#  id            :integer          not null, primary key
#  name          :string
#  precedence    :integer
#  resource_type :string
#  resource_id   :integer
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_roles_on_name                                    (name) UNIQUE
#  index_roles_on_name_and_resource_type_and_resource_id  (name,resource_type,resource_id)
#  index_roles_on_resource_type_and_resource_id           (resource_type,resource_id)
#

##
# Represents user roles.
# SEE: https://github.com/RolifyCommunity/rolify
#
class Role < ApplicationRecord
  SUPERADMIN = "keyros"
  OWNER = "owner"
  ADMIN = "admin"
  EDITOR = "editor"
  OPERATOR = "operator"
  COMMENTATOR = "commentator"
  USER = "user"
  API = "api"
  HIDDEN = [API].freeze

  has_many :users, dependent: :nullify

  scope :precedence, -> role { where("precedence <= ?", role[:precedence]) }
  scope :visible, -> { where.not(name: [SUPERADMIN]) }
  scope :visible_by, -> user, organisation { user.superadmin? && !organisation ? unscoped.all : visible }
  scope :hidden, -> { where(name: HIDDEN) }
  scope :by_precedence, -> { order precedence: :asc }
  validates :name, presence: true, uniqueness: true

  def self.admin
    find_by name: ADMIN
  end

  def self.user
    find_by name: USER
  end

  def self.editor
    find_by name: EDITOR
  end

  def self.default
    editor
  end


  def self.commentator
    find_by name: COMMENTATOR
  end

  def self.owner
    find_by name: OWNER
  end

  def hidden
    HIDDEN_ROLES.include? name
  end

  def to_s
    name
  end
end
