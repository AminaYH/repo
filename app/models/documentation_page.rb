# frozen_string_literal: true

# == Schema Information
#
# Table name: documentation_pages
#
#  id                                             :bigint           not null, primary key
#  position(Page position in the documentation)   :integer          default(0), not null
#  roles(List of roles that can access this page) :jsonb            not null, is an Array
#  title(Page title)                              :string(255)      default("Sans titre"), not null
#  view_path(Path to the view file)               :string           not null
#  created_at                                     :datetime         not null
#  updated_at                                     :datetime         not null
#  parent_page_id(Parent page)                    :bigint
#
# Indexes
#
#  index_documentation_pages_on_parent_page_id  (parent_page_id)
#
# Foreign Keys
#
#  fk_rails_...  (parent_page_id => documentation_pages.id)
#
class DocumentationPage < ApplicationRecord
  ROOT_PATH = "documentation"
  belongs_to :parent_page, class_name: "DocumentationPage", optional: true, inverse_of: :child_pages
  has_many :child_pages,
           class_name: "DocumentationPage",
           foreign_key: :parent_page_id,
           inverse_of: :parent_page,
           dependent: :nullify
  validates :title, presence: true, length: {maximum: 255}, allow_blank: false
  validates :title, uniqueness: {scope: :parent_page_id}
  validates :position, presence: true, numericality: {only_integer: true}
  validates :view_path, presence: true
  validates :roles, presence: true, allow_blank: false, length: {minimum: 1}
  validate :parent_page_is_not_child, if: -> { parent_page.present? }
  validate :parent_page_is_not_self, if: -> { parent_page.present? }
  validate :view_path_is_valid, if: -> { view_path.present? }
  validate :roles_are_valid, if: -> { roles.present? }
  before_validation :set_default_values
  before_validation :compact_roles
  before_save :set_slug

  scope :root_pages, -> { where(parent_page_id: nil) }
  scope :with_roles, -> roles { where("ARRAY[?]::varchar[] && roles", roles.map(&:name)) }

  def self.root_pages
    where parent_page_id: nil
  end

  def unused_view_paths
    view_paths = Dir.glob Rails.root.join("app/views/documentation/**/*.html.md")
    view_paths.map! { |path| path.sub Rails.root.join("app/views/").to_s, "" }
    view_paths.reject! { |path| self.class.where.not(id: id).select(:view_path).pluck(:view_path).include?(path) }
    view_paths
  end

  def path
    if parent_page.present?
      parent_page.path + [slug]
    else
      [ROOT_PATH, slug]
    end
  end

  private

  def set_default_values
    self.roles = ["admin"] if roles.blank?
  end

  def set_slug
    self.slug = title.parameterize
  end

  def compact_roles
    self.roles = roles.filter(&:present?)
  end

  def parent_page_is_not_child
    errors.add :parent_page, "cannot be a child page" if parent_page.parent_page.present?
  end

  def parent_page_is_not_self
    errors.add :parent_page, "cannot be itself" if parent_page == self
  end

  def view_path_is_valid
    return if File.exist? Rails.root.join("app", "views", view_path)

    errors.add :view_path, "is not a valid path: " + Rails.root.join("app", "views", view_path).to_s
  end

  def roles_are_valid
    valid_roles = Role.all.map(&:name)
    roles.map(&:to_s).each do |role|
      errors.add :roles, "contains an invalid role: #{role.inspect}" if valid_roles.exclude? role
    end
  end
end
