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
require "rails_helper"
require "shoulda/matchers"

RSpec.describe Organisation, type: :model do
  subject(:organisation) { described_class.new }

  describe "associations" do
    it { expect(organisation).to have_many(:maps).dependent(:destroy) }
    it { expect(organisation).to have_many(:users).dependent(:destroy) }
    it { expect(organisation).to have_many(:contacts).dependent(:destroy) }
    it { expect(organisation).to have_many(:assets).dependent(:destroy) }
    it { expect(organisation).to have_many(:shelters).dependent(:destroy) }
    it { expect(organisation).to have_many(:vehicles).dependent(:destroy) }
    it { expect(organisation).to have_many(:documents).dependent(:destroy) }
    it { expect(organisation).to have_many(:action_plans).dependent(:destroy) }
    it { expect(organisation).to have_many(:layers).dependent(:destroy) }
    it { expect(organisation).to have_many(:forecastable_models).dependent(:destroy) }
    it { expect(organisation).to have_many(:crisis_cells).dependent(:destroy) }
    it { expect(organisation).to have_many(:events).dependent(:destroy) }
    it { expect(organisation).to have_many(:contexts).dependent(:destroy) }

    # Associations avec options spécifiques
    it { expect(organisation).to have_many(:user_roles).through(:users).source(:role) }
    it { expect(organisation).to have_many(:conversations).through(:contexts) }

    it {
      expect(organisation).to have_many(:children).class_name("Organisation").dependent(:nullify).inverse_of(:parent)
    }

    it { expect(organisation).to belong_to(:parent).class_name("Organisation").optional }

    # Associations Active Storage
    it { expect(organisation).to have_one_attached(:logo) }
    it { expect(organisation).to have_many_attached(:uploads) }

    # Tests supplémentaires pour les associations polymorphiques ou complexes
    describe "user_roles association" do
      let(:organisation) { create :organisation }
      let(:user) { create :user, organisation: organisation }

      before do
        user.role = Role.user
        user.save
      end

      it "returns the roles of its users" do
        expect(organisation.user_roles).to include(Role.user)
      end
    end

    describe "children association" do
      let(:parent_org) { create :organisation }
      let(:child_org) { create :organisation, parent: parent_org }

      it "returns child organisations" do
        expect(parent_org.children).to include(child_org)
      end

      it "sets the inverse parent association" do
        expect(child_org.parent).to eq(parent_org)
      end
    end

    describe "conversations association" do
      let(:organisation) { create :organisation }
      let(:context) { create :context, organisation: organisation }
      let(:conversation) { create :conversation, context: context }

      it "returns conversations through contexts" do
        expect(organisation.conversations).to include(conversation)
      end
    end
  end

  describe "validations" do
    subject { build :organisation }

    it { expect(organisation).to validate_presence_of(:name) }
    # it { expect(organisation).to validate_presence_of(:license) }

    it "validates that nb_admins is at least 2" do
      organisation = build :organisation, nb_admins: 1
      expect(organisation).not_to be_valid
      expect(organisation.errors[:nb_admins]).to include(I18n.t("activerecord.errors.models.organisation.greater_than_2"))
    end

    it "validates that nb_users is at least nb_admins" do
      organisation = build :organisation, nb_admins: 3, nb_users: 2
      expect(organisation).not_to be_valid
      expect(organisation.errors[:nb_users]).to include(I18n.t("activerecord.errors.models.organisation.nb_users_more_than_nb_admins"))
    end
  end

  describe "role count validations" do
    let(:organisation) { create :organisation, nb_admins: 3, nb_users: 7 }

    before do
      create_list :user, 3, organisation:, role: Role.admin
      create_list :user, 4, organisation:, role: Role.user
    end

    it "ensures actual admin count is <= nb_admins" do
      admin_count = organisation.user_roles.where("precedence < ?", 40).count
      expect(admin_count).to be <= organisation.nb_admins
    end

    it "ensures actual user count is <= nb_users" do
      user_count = organisation.user_roles.count
      expect(user_count).to be <= organisation.nb_users
    end

    context "when admin count exceeds nb_admins" do
      it "fails validation" do
        organisation.nb_admins = 2
        expect(organisation).not_to be_valid
        expect(organisation.errors[:nb_admins]).to include(I18n.t("activerecord.errors.models.organisation.admin_quota_exceeded"))
      end
    end

    context "when user count exceeds nb_users" do
      it "fails validation" do
        organisation.nb_users = 6
        expect(organisation).not_to be_valid
        expect(organisation.errors[:nb_users])
          .to include(I18n.t("activerecord.errors.models.organisation.user_quota_exceeded"))
      end
    end
  end

  describe "hierarchy validation" do
    it "allows one level of hierarchy" do
      parent = create :organisation
      child = build :organisation, parent: parent
      expect(child).to be_valid
    end

    it "prevents more than one level of hierarchy" do
      grandparent = create :organisation
      parent = create :organisation, parent: grandparent
      child = build :organisation, parent: parent
      expect(child).not_to be_valid
      expect(child.errors[:parent]).to include(I18n.t("activerecord.errors.models.organisation.organisation_lineage_limited_to_one"))
    end
  end

  describe "resource sharing" do
    let(:parent) { create :organisation }
    let(:child) { create :organisation, parent: parent }
    let(:sibling) { create :organisation, parent: parent }
    let(:contact) { create :contact, organisation: parent }

    it "tracks shared resources from parent" do
      ResourceShare.create!(
        source_organisation: parent,
        target_organisation: child,
        resource: contact,
        share_scope: :specific_resource,
        share_target: :specific_organisation
      )
      expect(child.resources_shared_with_me("Contact")).to include(contact)
    end

    it "tracks shared all resources from parent" do
      ResourceShare.create!(
        source_organisation: parent,
        target_organisation: child,
        resource: contact,
        share_scope: :all_resources,
        share_target: :specific_organisation
      )
      expect(child.resources_shared_with_me("Contact")).to include(contact)
    end
  end

  describe "#desactivate!" do
    let(:organisation) { create :organisation }
    let(:child_org) { create :organisation, parent: organisation }

    before do
      organisation.reload
      child_org.reload
    end

    it "sets desactivated_at to current time" do
      expect { organisation.desactivate! }
        .to change(organisation, :desactivated_at).from(nil)
    end

    it "marks all child organisations as desactivated" do
      organisation.desactivate!
      expect(child_org.reload.desactivated_at).not_to be(nil)
    end

    it "does not raise errors when there are no children" do
      organisation.children.destroy_all
      expect { organisation.desactivate! }
        .not_to raise_error
    end
  end

  describe "#admin_count" do
    let(:organisation) { create :organisation }

    context "with no admins" do
      it "returns 0" do
        expect(organisation.admin_count).to eq(0)
      end
    end

    context "with direct admins" do
      before do
        create :user, :admin, organisation: organisation
        create :user, :admin, organisation: organisation
      end

      it "counts direct admins" do
        expect(organisation.admin_count).to eq(2)
      end
    end

    context "with child organisation admins" do
      let(:child_org) { create :organisation, parent: organisation }

      before { create :user, :admin, organisation: child_org }

      it "includes child organisation admins" do
        expect(organisation.admin_count).to eq(1)
      end
    end
  end

  describe "#user_count" do
    let(:organisation) { create :organisation }

    context "with no users" do
      it "returns 0" do
        expect(organisation.user_count).to eq(0)
      end
    end

    context "with direct users" do
      before { create_list :user, 3, organisation: organisation }

      it "counts direct users" do
        expect(organisation.user_count).to eq(3)
      end
    end

    context "with child organisation users" do
      let(:child_org) { create :organisation, parent: organisation }

      before { create_list :user, 2, organisation: child_org }

      it "includes child organisation users" do
        expect(organisation.user_count).to eq(2)
      end
    end
  end

  describe "#admin_max" do
    let(:organisation) { build :organisation }

    context "when root organisation" do
      before { organisation.parent = nil }

      context "with nb_admins set" do
        before { organisation.nb_admins = 5 }

        it "returns nb_admins" do
          expect(organisation.admin_max).to eq(5)
        end
      end

      context "without nb_admins set" do
        before { organisation.nb_admins = nil }

        it "returns default 999" do
          expect(organisation.admin_max).to eq(999)
        end
      end
    end

    context "when child organisation" do
      let(:parent) { create :organisation, nb_admins: 10, nb_users: 10 }
      let(:organisation) { build :organisation, parent: parent, nb_admins: 5 }

      before do
        create_list :user, 3, organisation: parent, role: Role.admin
        create_list :user, 2, organisation: organisation, role: Role.admin
      end

      it "calculates available admin slots from parent" do
        # Parent has 10 max, 3 used, child has 2 used
        # Available = 10 - 3 = 7
        # Child's max is min(5, 7) = 5
        expect(organisation.admin_max).to eq(5)
      end

      context "when parent has unlimited admins" do
        before { parent.nb_admins = nil }

        it "returns child nb_admins" do
          expect(organisation.admin_max).to eq(5)
        end
      end
    end
  end

  describe "#user_max" do
    let(:organisation) { build :organisation }

    context "when root organisation" do
      before { organisation.parent = nil }

      context "with nb_users set" do
        before { organisation.nb_users = 100 }

        it "returns nb_users" do
          expect(organisation.user_max).to eq(100)
        end
      end

      context "without nb_users set" do
        before { organisation.nb_users = nil }

        it "returns default 9999" do
          expect(organisation.user_max).to eq(9999)
        end
      end
    end

    context "when child organisation" do
      let(:parent) { create :organisation, nb_users: 50 }
      let(:organisation) { build :organisation, parent: parent, nb_users: 20 }

      before do
        create_list :user, 10, organisation: parent
        create_list :user, 5, organisation: organisation
      end

      it "calculates available user slots from parent" do
        # Parent has 50 max, 10 used
        # Available = 50 - 10 = 40
        # Child's max is min(20, 40) = 20
        expect(organisation.user_max).to eq(20)
      end

      context "when parent has unlimited users" do
        before { parent.nb_users = nil }

        it "returns child nb_users" do
          expect(organisation.user_max).to eq(20)
        end
      end
    end
  end
end
