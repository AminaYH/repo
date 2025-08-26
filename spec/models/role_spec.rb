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
# spec/models/role_spec.rb
require "rails_helper"

# RSpec.describe Role, type: :model do
#   # Définir des constantes pour les tests
#   let(:superadmin_role) { described_class.find_by name: described_class::SUPERADMIN }
#   let(:hidden_role) { create :role, name: "api" }
#   let(:editor_role) { described_class.admin }
#   let(:owner_role) { described_class.owner }
#   let(:admin_role) { described_class.find_by name: described_class::ADMIN }
#   let(:user_role) { described_class.user }

#   describe "validations" do
#     subject(:role) { build :role }

#     it { expect(role).to validate_presence_of(:name) }
#     it { expect(role).to validate_uniqueness_of(:name) }
#   end

#   describe "default scope" do
#     it "orders roles by precedence ascending by default" do
#       expect(described_class.all).to eq([superadmin_role, owner_role, admin_role, editor_role, described_class.find_by(name: described_class::OPERATOR), described_class.find_by(name: described_class::COMMENTATOR), user_role])
#     end
#   end

#   describe ".precedence" do
#     it "returns roles with precedence less than or equal to the given role" do
#       expect(described_class.precedence(admin_role)).to contain_exactly(superadmin_role, owner_role, admin_role)
#     end

#     it "works with a role hash parameter" do
#       expect(described_class.precedence(precedence: 40)).to contain_exactly(
#         superadmin_role,
#         owner_role,
#         admin_role,
#         editor_role
#       )
#     end
#   end

#   describe ".visible" do
#     it "excludes the superadmin role" do
#       expect(described_class.visible).to contain_exactly(hidden_role, user_role, admin_role, owner_role, editor_role, described_class.find_by(name: described_class::OPERATOR), described_class.find_by(name: described_class::COMMENTATOR))
#     end
#   end

#   describe ".hidden" do
#     it "returns only the hidden role" do
#       expect(described_class.hidden).to contain_exactly(hidden_role)
#     end
#   end

#   describe ".visible_by" do
#     context "when user is superadmin and no organisation" do
#       let(:superadmin_user) { create :user, :superadmin }

#       it "returns all roles unscoped" do
#         expect(described_class.visible_by(superadmin_user, nil)).to contain_exactly(
#           hidden_role, user_role, owner_role, editor_role, admin_role, superadmin_role,described_class.find_by(name: described_class::OPERATOR), described_class.find_by(name: described_class::COMMENTATOR)
#         )
#       end
#     end

#     context "when user is not superadmin" do
#       let(:regular_user) { create :user }
#       let(:organisation) { create :organisation }

#       it "returns only visible roles" do
#         expect(described_class.visible_by(regular_user, organisation)).to contain_exactly(
#           hidden_role, user_role, admin_role, editor_role, owner_role,described_class.find_by(name: described_class::OPERATOR), described_class.find_by(name: described_class::COMMENTATOR)
#         )
#       end
#     end
#   end
# end
