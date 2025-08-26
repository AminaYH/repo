# frozen_string_literal: true

# == Schema Information
#
# Table name: organisations
#
#  id                 :bigint           not null, primary key
#  allow_api_users    :boolean          default(FALSE)
#  desactivated_at    :datetime
#  expire_at          :datetime
#  filter             :string
#  license            :string
#  name               :string
#  nb_admins          :integer
#  nb_users           :integer
#  population_by_home :float
#  workspace          :string
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  parent_id          :integer
#
# Foreign Keys
#
#  fk_rails_...  (parent_id => organisations.id)
#
class Organisation < ApplicationRecord
  has_many :maps, dependent: :destroy
  has_many :users, dependent: :destroy
  has_many :user_roles, through: :users, source: :role
  has_many :contacts, dependent: :destroy
  has_many :assets, dependent: :destroy
  has_many :shelters, dependent: :destroy
  has_many :vehicles, dependent: :destroy
  has_many :documents, dependent: :destroy
  has_many :placemarks, dependent: :destroy
  has_many :action_plans, dependent: :destroy

  has_many :layers, dependent: :destroy
  has_many :forecastable_models, dependent: :destroy
  has_many :crisis_cells, dependent: :destroy
  has_many :events, dependent: :destroy
  has_many :children, class_name: "Organisation", foreign_key: "parent_id", dependent: :nullify, inverse_of: :parent
  has_many :contexts, dependent: :destroy
  has_many :conversations, through: :contexts
  belongs_to :parent, class_name: "Organisation", optional: true

  has_many :resource_shares, dependent: :destroy, inverse_of: :source_organisation

  has_one_attached :logo, dependent: :destroy
  has_many_attached :uploads, dependent: :destroy
  before_create :set_workspace
  before_destroy :purge_threats
  after_create :create_schema
  after_create :set_default_cells
  before_save :make_logo_public

  alias models forecastable_models

  validates :name, presence: true, uniqueness: true
  # validates :license, presence: true
  validates :nb_admins, numericality: {greater_than_or_equal_to: 2, message: :greater_than_2, allow_nil: true}
  validate :validate_role_counts
  validate :validate_hierarchy_depth

  scope :index_ordered, -> { order(desactivated_at: :desc, name: :asc) }

  def self.public_org
    where(name: "Public").first
  end

  def set_workspace
    self.workspace = I18n.transliterate(name).gsub(/\W/, "").downcase
  end

  def keyros?
    name == "Public"
  end

  def owner_count
    Rails.logger.silence Logger::INFO do
      user_roles.precedence(Role.owner).count || 0
    end
  end

  def admin_count
    Rails.logger.silence Logger::INFO do
      (user_roles.precedence(Role.editor).count + children.sum(&:admin_count)) || 0
    end
  end

  def user_count
    Rails.logger.silence Logger::INFO do
      users.count + children.sum(&:user_count)
    end
  end

  def admin_max
    Rails.logger.silence Logger::INFO do
      return nb_admins || 999 if parent.nil?

      [nb_admins || 999, parent.admin_max - parent.admin_count + admin_count].min
    end
  end

  def user_max
    Rails.logger.silence Logger::INFO do
      return nb_users || 9999 if parent.nil?

      [nb_users || 999, parent.user_max - parent.user_count + user_count].min
    end
  end

  def authorized_maps
    return Map.all if keyros?

    maps
  end

  def authorized_users
    return User if keyros?

    User.where organisation_id: [id] + children.pluck(:id)
  end

  def authorized_layers
    return Layer.all if keyros?

    layers.or Organisation.public_org.layers
  end

  def authorized_forecastable_models
    return ForecastableModel if keyros?

    return parent.forecastable_models if parent

    forecastable_models
  end

  def authorized_forecast_bulletins
    return ForecastBulletin if keyros?

    forecastable_models = self.forecastable_models
    forecastable_models = parent.forecastable_models if parent
    ForecastBulletin.where forecast_alternative: ForecastAlternative.where(forecastable_model: forecastable_models)
  end

  def bulletins
    authorized_forecast_bulletins
  end

  def authorized_events
    return Event if keyros?

    events
  end

  def authorized_contacts
    return Contact if keyros?

    contacts
  end

  def authorized_assets
    return Asset if keyros?

    assets
  end

  def authorized_shelters
    return Shelter if keyros?

    shelters
  end

  def authorized_vehicles
    return Vehicle if keyros?

    vehicles
  end

  def authorized_documents
    return Document if keyros?

    documents
  end

  def authorized_placemarks
    return Placemark if keyros?

    placemarks
  end

  def authorized_action_plans
    return ActionPlan if keyros?

    action_plans
  end

  def authorized_crisis_cells
    return CrisisCell if keyros?

    crisis_cells
  end

  def search_features query, format, stakes_only
    addr_bonus = /^\d/.match?(query) ? 0.3 : 0
    sql = authorized_layers.stake.map { |l| "(#{l.search_features(query, format).to_sql})" }
                           .join(" UNION ALL ")
    if !stakes_only && authorized_layers.adress.count.positive?
      sql += " UNION ALL " + authorized_layers.adress.map do |l|
        l.search_features(query, "adress", addr_bonus).to_sql
      end.join(" UNION ALL ")
    end
    results = execute_sql! sql
    if results.length.positive?
      best = results[0]["rank"]
      results = results.select { |r| r["rank"] <= best * 2 }
    end
    results.sort_by { |s| s["rank"] }
           .first 5
  end

  # def search_features query, format
  #   results = authorized_layers.stake.map { |l| l.search_features query, format }
  #                              .flatten.uniq

  #   results += authorized_layers.adress.map { |l| l.search_features query, "adress" }
  #                               .flatten.uniq

  #   if results.length.positive?
  #     best = results[0]["rank"]
  #     results = results.select { |r| r["rank"] <= 2 * best }
  #   end
  #   results.sort_by { |s| s["rank"] }
  #          .first 5
  # end

  def search_adress query
    results = authorized_layers.adress.map { |l| l.search_features query, "adress" }
                               .flatten.uniq.sort_by { |s| s["rank"] }
    if results.length.positive?
      best = results[0]["rank"]
      results = results.select { |r| r["rank"] <= best * 2 }
    end
    results.first 10
  end

  delegate :scenario, to: :layers

  def stakes
    layers.stake
  end

  def references
    layers.provider
  end

  def share_all_resources_of_type resource_type, options = {}
    resource_type = resource_type.to_s.classify.constantize
    resource_type.share_all_with self, options
  end

  def my_sharings resource_type: nil, share_scope: nil
    query = resource_shares
    query = query.where(resource_type: resource_type.to_s) if resource_type.present?
    query = query.where(share_scope: share_scope) if share_scope.present?
    query.distinct
  end

  # Returns ResourceShare records (with optional resource_type filtering)
  def shared_resources resource_type = nil
    query = ResourceShare.where(target_organisation: self)
                         .or(ResourceShare.where(share_target: :all_siblings)
        .where("source_organisation_id IN (?)", siblings.pluck(:id)))

    query = query.where(resource_type: resource_type.to_s) if resource_type.present?
    query.distinct
  end

  # Returns actual resource instances (with optional resource_type filtering)
  def resources_shared_with_me resource_type = nil
    if resource_type.present?
      resource_class = resource_type.to_s.classify.constantize
      resource_class.where id: shared_resources(resource_type).pluck(:resource_id)
    else
      # For mixed resource types, we need to handle each type separately
      shared_resources.group_by(&:resource_type).flat_map do |type, shares|
        type.classify.constantize.where id: shares.pluck(:resource_id)
      end
    end
  end

  # Helper method to find all sibling organisations (including parent)
  def siblings
    return children unless parent

    parent.children.where(desactivated_at: nil).where.not(id: id).or(Organisation.where(id: parent.id)).where(desactivated_at: nil)
  end

  def desactivate!
    update desactivated_at: Time.zone.now

    children.each(&:desactivate!)
  end

  private

  def purge_threats
    scenario.each { |sc| sc.implied_threats.delete_all }
  end

  class OrganisationKeyProvider
    def encryption_key
      encrypts workspace
    end

    def decryption_keys _encrypted_message
      encrypts workspace
    end
  end

  def encryption_key
    Organisation::OrganisationKeyProvider.new
  end

  def create_schema
    Organisation.connection.execute "CREATE SCHEMA IF NOT EXISTS #{workspace}"
  end

  def set_default_cells
    return unless ActiveRecord::Base.connection.table_exists? "crisis_cells"
    return if crisis_cells.any?

    CrisisCell::DEFAULT_CELLS.each do |cell|
      c = CrisisCell.create! organisation: self, name: cell[:name], color: cell[:color]
      c.fa_icon = cell[:icon]
      c.save!
    end
  end

  def validate_role_counts
    if nb_admins.present? && nb_users.present? && nb_users < nb_admins
      errors.add :nb_users,
                 :nb_users_more_than_nb_admins,
                 default: "must be greater than or equal to the number of admins"
    end

    return if users.none?

    if admin_count > admin_max
      errors.add :nb_admins,
                 :admin_quota_exceeded,
                 default: "Number of admin roles exceeds the allowed limit (max: #{nb_admins})"
    end

    return if user_count <= user_max

    errors.add :nb_users,
               :user_quota_exceeded,
               default: "Number of user roles exceeds the allowed limit (max: #{nb_users})"
  end

  def validate_hierarchy_depth
    return unless parent && parent.parent

    errors.add :parent, :organisation_lineage_limited_to_one, default: "cannot have more than one level of hierarchy"
  end

  def make_logo_public
    return unless logo.attached?

    logo.attachment.update! metadata: {public: true}
  end
end
