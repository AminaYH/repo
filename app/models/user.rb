# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                                                  :bigint           not null, primary key
#  api_only(If true, the user can only access the API) :boolean          default(FALSE), not null
#  api_token                                           :string
#  confirmation_sent_at                                :datetime
#  confirmation_token                                  :string
#  confirmed_at                                        :datetime
#  current_sign_in_at                                  :datetime
#  current_sign_in_ip                                  :inet
#  email                                               :string           default("")
#  encrypted_password                                  :string           default("")
#  failed_attempts                                     :integer          default(0), not null
#  first_name                                          :string
#  is_ad                                               :boolean          default(FALSE), not null
#  last_name                                           :string
#  last_sign_in_at                                     :datetime
#  last_sign_in_ip                                     :inet
#  locked_at                                           :datetime
#  remember_created_at                                 :datetime
#  reset_password_sent_at                              :datetime
#  reset_password_token                                :string
#  sign_in_count                                       :integer          default(0), not null
#  unconfirmed_email                                   :string
#  unlock_token                                        :string
#  username                                            :string
#  created_at                                          :datetime         not null
#  updated_at                                          :datetime         not null
#  default_map_id                                      :bigint
#  organisation_id                                     :bigint
#  role_id                                             :bigint           not null
#  unique_session_id                                   :string
#
# Indexes
#
#  index_users_on_default_map_id        (default_map_id)
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_organisation_id       (organisation_id)
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_role_id               (role_id)
#  index_users_on_username              (username) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (default_map_id => maps.id)
#  fk_rails_...  (organisation_id => organisations.id)
#  fk_rails_...  (role_id => roles.id)
#

##
# Represents a user of the application
class User < ApplicationRecord
  authentication_strategies = %i[database_authenticatable rememberable session_limitable trackable]
  attr_accessor :skip_session_limitable

  authentication_strategies.push :ldap_authenticatable if Settings.ldap_authenticatable
  authentication_strategies.push :saml_authenticatable if Settings.saml_authenticatable
  authentication_strategies += %i[async confirmable recoverable] unless Settings.mailer_disabled
  # rolify
  validates :email, presence: true, unless: :is_ad
  validates :username, presence: true, uniqueness: true
  validates :email, presence: true, uniqueness: {case_sensitive: false}
  validates :password, confirmation: true
  validate :password_complexity

  has_and_belongs_to_many :maps
  belongs_to :organisation
  belongs_to :default_map, class_name: :Map, optional: true
  belongs_to :role

  has_many :activities, dependent: :destroy, inverse_of: :created_by, class_name: "Event", as: :created_by
  has_many :events, as: :eventable, dependent: :destroy, inverse_of: :eventable
  has_many :conversations, dependent: :nullify
  has_many :crisis_cells_users, dependent: :destroy
  has_many :crisis_cells, through: :crisis_cells_users, source: :crisis_cell

  validate :validate_last_owner
  validate :validate_admin_limits
  validate :validate_user_limits

  before_validation :set_username, on: :create
  # validate :validate_role_limits!
  encrypts :api_token

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise(*authentication_strategies)
  # , :validatable

  after_create :assign_default_role
  accepts_nested_attributes_for :role
  accepts_nested_attributes_for :crisis_cells

  default_scoped { order :username }

  scope :visible_by,
        lambda { |user|
          if user.superadmin?
            # Remove scope based on roles to allow superadmin to see all users
            unscope where: :id
          else
            hidden_users = Role.where(name: Role::SUPERADMIN).pluck(:id)
            where.not id: hidden_users
          end
        }
  scope :standard,
        lambda {
          hidden_users = Role.where(name: Role::SUPERADMIN).pluck(:id)
          where(api_only: false).where.not(id: hidden_users)
        }
  scope :api, -> { where(api_only: true) }
  scope :not_api, -> { where(api_only: false) }

  def to_s
    username
  end

  def name
    if [first_name, last_name].all?(&:present?)
      "#{first_name} #{last_name}"
    else
      username
    end
  end

  # The flipper_id is used by flipper to identify a user
  # It is used to enable/disable features for a user
  # @return [String] the user id
  # @see https://github.com/jnunemaker/flipper
  def flipper_id
    "#{self.class.name};#{id}"
  end

  def hidden?
    self.class.visible_by(self.class.standard.first).where(id:).empty?
  end

  # Returns true if the user is a superadmin
  # @return [Boolean] true if the user is a superadmin
  # @see Role::SUPERADMIN
  def superadmin?
    Rails.logger.silence Logger::INFO do
      role && role.name == Role::SUPERADMIN
    end
  end

  def has_role? role_name, strict: false
    Rails.logger.silence Logger::INFO do
      return role && role.name == role_name.to_s if strict

      role && role.precedence <= (Role.find_by(name: role_name.to_s) || {precedence: 100})[:precedence]
    end
  end

  # Returns true if user can have multiple sessions at once
  # @return [Boolean] true if user can have multiple sessions at once
  # @see https://github.com/phatworx/devise_security_extension#session-limitable
  def skip_session_limitable?
    email == "demo@keyros.org" ||
      skip_session_limitable || false
  end

  # Returns the features that user is authorized to use
  # @return [String] the feature names that user is authorized to use
  def authorized_features
    enabled_features
      .select { |feature| feature_authorized?(feature) }
      .map(&:name)
  end

  # Returns the features that are enabled for the user
  # @return [Array<Flipper::Feature>] the features that are enabled for the user
  def enabled_features
    Flipper.features
           .select { |feature| Flipper.enabled? feature.name, self }
  end

  # Generates a new api token for the user
  # @todo: if user is updated, method should be `generate_token!`
  def generate_token
    token = SecureRandom.urlsafe_base64 16
    self.api_token = token
    save!
  end

  # Deletes the user's api token
  # @todo: if user is updated, method should be `delete_token!`
  def delete_token
    self.api_token = nil
  end

  def api_token_display
    return unless api_token

    if (Time.zone.now - updated_at) < 60
      api_token
    else
      "**************************"
    end
  end

  # Callback to apply to user before an LDAP authentication
  def ldap_before_save
    id_attribute = ENV.fetch "LDAP_LOGIN_ATTRIBUTE"
    self.email = if id_attribute.present?
                   Devise::LDAP::Adapter.get_ldap_param(username, id_attribute).try(:first)
                 else
                   "#{username}@ldap.dummy"
                 end
    self.is_ad = true
    self.encrypted_password = nil
  end

  # Returns the roles visible par this user
  # @return [ActiveRecord::Relation] the roles visible par this user
  def visible_roles
    Role.visible_by self, nil
  end

  def admin?
    role.precedence <= Role.admin.precedence
  end

  def editor?
    role.precedence <= Role.editor.precedence
  end

  def has_cell? cell
    crisis_cells.include? cell
  end

  def add_role role_name
    update role: Role.find_by(name: role_name.to_s)
  end

  private

  # Assigns the default role to the user
  def assign_default_role
    add_role :user if role.nil?
  end

  # Returns true if the user is authorized to use the feature
  # @param feature [Flipper::Feature] the feature to check
  # @return [Boolean] true if the user is authorized to use the feature
  # @see Flipper::Feature
  def feature_authorized? feature
    policy_name, action = feature.name.to_s.split "#"
    policy = Pundit.policy self, policy_name.singularize.to_sym
    policy.try(:"#{action || "index"}?")
  end

  # Sets the username to the email if it is blank
  # @return [void]
  def set_username
    self.username = email if username.blank?
  end

  def password_complexity
    # Regexp extracted from https://stackoverflow.com/questions/19605150/regex-for-password-must-contain-at-least-eight-characters-at-least-one-number-a
    return if password.blank? || password =~ /^(?=.*?[A-Z])(?=.*?[a-z])(?=.*?[0-9])(?=.*?[#?!@$%^&*-]).{8,70}$/

    errors.add :password, I18n.t("users.password_complexity")
  end

  def validate_last_owner
    return unless role_id_changed? && role_id_was == Role.owner.id
    return if organisation.owner_count > 1

    errors.add :base, :cannot_remove_the_last_owner, default: "Cannot remove the last owner of the organisation"
  end

  def validate_admin_limits
    return unless organisation && role

    # Count all users with roles that have precedence > editor (30)
    current_admin_count = organisation.admin_count

    return if role.precedence > Role.editor.precedence

    # For updates, check if we're changing to an admin role
    if new_record? || (persisted? && role_id_changed? &&
                      role_id_was && Role.find(role_id_was).precedence > Role.editor.precedence)

      current_admin_count += 1
    end

    return if current_admin_count <= organisation.admin_max

    errors.add :base, :organisation_admin_quota_exceeded, default: "Number of admin roles exceeds the allowed limit"
  end

  def validate_user_limits
    return unless organisation

    current_user_count = organisation.users.count
    return unless new_record? && current_user_count >= organisation.user_max

    errors.add :base, :organisation_user_quota_exceeded, default: "Number of user roles exceeds the allowed limit"
  end

  class MaximumRoleCountReached < StandardError; end
end
