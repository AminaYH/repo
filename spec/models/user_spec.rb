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
# spec/models/user_spec.rb
require "rails_helper"

RSpec.describe User, type: :model do
  subject(:user) { build :user }

  let(:organisation) { create :organisation, nb_admins: 2, nb_users: 5 }

  let(:owner_role) { Role.find_or_create_by name: "owner", precedence: 10 }
  let(:admin_role) { Role.find_or_create_by name: "admin", precedence: 20 }
  let(:user_role) { Role.find_or_create_by name: "user", precedence: 90 }

  describe "associations" do
    it { expect(user).to have_and_belong_to_many(:maps) }
    it { expect(user).to belong_to(:organisation) }
    it { expect(user).to belong_to(:default_map).class_name("Map").optional }
    it { expect(user).to belong_to(:role) }

    it { expect(user).to have_many(:activities).dependent(:destroy) }

    it { expect(user).to have_many(:events).dependent(:destroy) }
    it { expect(user).to have_many(:conversations).dependent(:nullify) }
  end

  describe "validations" do
    it { expect(user).to validate_presence_of(:email) }
    it { expect(user).to validate_uniqueness_of(:email).case_insensitive }
    it { expect(user).to belong_to(:organisation) }
    it { expect(user).to belong_to(:role) }
  end

  describe "password validations" do
    let(:password) { "ValidPass123!" }
    let(:user) { build :user, password: password, password_confirmation: password }

    it { expect(user).to validate_confirmation_of(:password) }

    context "when password is valid" do
      it "is valid" do
        expect(user).to be_valid
      end
    end

    context "when password is too short" do
      let(:password) { "Short1!" }

      it "is invalid" do
        expect(user).not_to be_valid
        expect(user.errors[:password]).to include(I18n.t("users.password_complexity"))
      end
    end

    context "when password lacks uppercase letter" do
      let(:password) { "nouppercase1!" }

      it "is invalid" do
        expect(user).not_to be_valid
        expect(user.errors[:password]).to include(I18n.t("users.password_complexity"))
      end
    end

    context "when password lacks lowercase letter" do
      let(:password) { "NOLOWERCASE1!" }

      it "is invalid" do
        expect(user).not_to be_valid
        expect(user.errors[:password]).to include(I18n.t("users.password_complexity"))
      end
    end

    context "when password lacks digit" do
      let(:password) { "NoDigitHere!" }

      it "is invalid" do
        expect(user).not_to be_valid
        expect(user.errors[:password]).to include(I18n.t("users.password_complexity"))
      end
    end

    context "when password lacks special character" do
      let(:password) { "NoSpecialChar1" }

      it "is invalid" do
        expect(user).not_to be_valid
        expect(user.errors[:password]).to include(I18n.t("users.password_complexity"))
      end
    end
  end

  describe "#to_s" do
    let(:user) { build :user, username: "testuser" }

    it "returns the username" do
      expect(user.to_s).to eq("testuser")
    end
  end

  describe "#name" do
    context "when both first_name and last_name are present" do
      let(:user) { build :user, first_name: "John", last_name: "Doe", username: "johndoe" }

      it "returns the full name" do
        expect(user.name).to eq("John Doe")
      end
    end

    context "when first_name is missing" do
      let(:user) { build :user, first_name: nil, last_name: "Doe", username: "johndoe" }

      it "returns the username" do
        expect(user.name).to eq("johndoe")
      end
    end

    context "when last_name is missing" do
      let(:user) { build :user, first_name: "John", last_name: nil, username: "johndoe" }

      it "returns the username" do
        expect(user.name).to eq("johndoe")
      end
    end

    context "when both first_name and last_name are missing" do
      let(:user) { build :user, first_name: nil, last_name: nil, username: "johndoe" }

      it "returns the username" do
        expect(user.name).to eq("johndoe")
      end
    end
  end

  describe "role change validations" do
    context "when changing the last owner" do
      it "prevents changing the role of the last owner" do
        owner = create(:user, :owner, organisation:)
        expect do
          owner.update role: admin_role
          owner.reload
        end.not_to(change(owner, :role))
        expect(owner.errors[:base]).to include(I18n.t("activerecord.errors.models.user.cannot_remove_the_last_owner"))
      end

      it "allows changing role if there are other owners" do
        organisation = create :organisation, nb_admins: 2, nb_users: 5
        owner = create(:user, :owner, organisation:)
        create :user, organisation: organisation, role: owner_role

        expect do
          owner.update role: admin_role
          owner.reload
        end.to change(owner, :role).to(admin_role)
      end
    end
  end

  describe "admin limit validations" do
    context "when creating a user with admin role" do
      it "fails if admin limit would be exceeded" do
        # Create 2 admins (limit is 2)
        create_list :user, 2, organisation: organisation, role: admin_role
        new_user = build :user, organisation: organisation, role: admin_role

        expect(new_user).not_to be_valid
        expect(new_user.errors[:base]).to include(I18n.t("activerecord.errors.models.user.organisation_admin_quota_exceeded"))
      end

      it "passes if admin limit would not be exceeded" do
        # Create 1 admin (limit is 2)
        create :user, organisation: organisation, role: admin_role

        new_user = build :user, organisation: organisation, role: admin_role

        expect(new_user).to be_valid
      end
    end

    context "when updating a user to admin role" do
      it "fails if admin limit would be exceeded" do
        # Create 2 admins (limit is 2)
        create_list :user, 2, organisation: organisation, role: admin_role
        user = create :user, organisation: organisation, role: user_role

        expect do
          user.update(role: admin_role)
        end.not_to(change { user.reload.role })
        expect(user.errors[:base]).to include(I18n.t("activerecord.errors.models.user.organisation_admin_quota_exceeded"))
      end
    end
  end

  describe "user limit validations" do
    it "fails if user limit would be exceeded" do
      # Create 5 users (limit is 5)
      create_list :user, 5, organisation: organisation, role: user_role

      new_user = build :user, organisation: organisation, role: user_role

      expect(new_user).not_to be_valid
      expect(new_user.errors[:base]).to include(I18n.t("activerecord.errors.models.user.organisation_user_quota_exceeded"))
    end

    it "passes if user limit would not be exceeded" do
      # Create 4 users (limit is 5)
      create_list :user, 4, organisation: organisation, role: user_role

      new_user = build :user, organisation: organisation, role: user_role

      expect(new_user).to be_valid
    end
  end

  describe "role precedence validations" do
    it "considers roles with precedence > editor as admins for limit checks" do
      # Create 2 users with roles that have precedence > 30 (admin limit is 2)
      create :user, organisation: organisation, role: owner_role
      create :user, organisation: organisation, role: admin_role

      new_user = build :user, organisation: organisation, role: user_role

      expect(new_user).to be_valid
    end

    it "fails when updating to a role that would exceed admin limits" do
      # Create 1 admin (limit is 2)
      create :user, organisation: organisation, role: admin_role
      user = create :user, organisation: organisation, role: user_role

      expect do
        user.update(role: owner_role)
      end.to change { user.reload.role }
        .to(owner_role)

      # Now try to create another admin-equivalent user
      another_user = build :user, organisation: organisation, role: admin_role
      expect(another_user).not_to be_valid
    end
  end

  describe "crisis_cells association" do
    let(:user) { create :user, organisation: organisation }

    context "when user add a crisis cell from a different organisation" do
      let(:other_org) { create :organisation }
      let(:crisis_cell) { create :crisis_cell, organisation: other_org }

      it "raise exception" do
        expect { user.crisis_cells << crisis_cell }
          .to raise_error(ArgumentError)
      end
    end

    context "when user has the crisis cell" do
      let(:crisis_cell) { create :crisis_cell, organisation: organisation }
      let(:other_cell) { create :crisis_cell, organisation: organisation }

      before do
        # Directly associate the crisis cell with the user
        user.crisis_cells << crisis_cell
      end

      it "returns true for the associated cell" do
        expect(user.has_cell?(crisis_cell)).to be true
      end

      it "returns false for a different cell" do
        expect(user.has_cell?(other_cell)).to be false
      end
    end

    context "when user does not have the crisis cell" do
      let(:crisis_cell) { create :crisis_cell, organisation: organisation }

      it "returns false" do
        expect(user.has_cell?(crisis_cell)).to be false
      end
    end

    context "when checking with nil" do
      it "returns false" do
        expect(user.has_cell?(nil)).to be false
      end
    end

    context "when user has multiple crisis cells" do
      let(:crisis_cell) { create :crisis_cell, organisation: organisation }
      let(:second_cell) { create :crisis_cell, organisation: organisation }
      let(:other_cell) { create :crisis_cell, organisation: organisation }

      before { user.crisis_cells << [crisis_cell, second_cell] }

      it "returns true for all associated cells" do
        expect(user.has_cell?(crisis_cell)).to be true
        expect(user.has_cell?(second_cell)).to be true
      end

      it "still returns false for non-associated cells" do
        expect(user.has_cell?(other_cell)).to be false
      end
    end
  end
end
