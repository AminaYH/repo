# == Schema Information
#
# Table name: conversations
#
#  id               :integer          not null, primary key
#  context_id       :integer
#  visibility       :string
#  user_id          :integer
#  crisis_cell_id   :integer
#  commentable_type :string           not null
#  commentable_id   :integer          not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
# Indexes
#
#  index_conversations_on_commentable     (commentable_type,commentable_id)
#  index_conversations_on_context_id      (context_id)
#  index_conversations_on_crisis_cell_id  (crisis_cell_id)
#  index_conversations_on_user_id         (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (context_id => contexts.id)
#  fk_rails_...  (crisis_cell_id => crisis_cells.id)
#  fk_rails_...  (user_id => users.id)
#
# spec/models/conversation_spec.rb
require "rails_helper"

RSpec.describe Conversation, type: :model do
  subject(:conversation) { described_class.new context: }

  let(:organisation) { create :organisation }
  let(:context) { create :context, organisation: }

  describe "associations" do
    it { expect(conversation).to belong_to(:context).optional }
    it { expect(conversation).to belong_to(:user).optional }
    it { expect(conversation).to belong_to(:crisis_cell).optional }
    it { expect(conversation).to belong_to(:commentable) }
    it { expect(conversation).to have_many(:messages).dependent(:destroy) }
  end

  describe "delegation" do
    it { expect(conversation.organisation).to eq(conversation.context.organisation) }
  end

  describe "scopes" do
    describe ".visible_by" do
      let(:user) { create :user }
      let(:superadmin) { create :user, :superadmin }
      let(:public_conversation) { create :conversation, :public }
      let(:private_conversation) { create :conversation, :private, user: }
      let(:crisis_cell_conversation) { create :conversation, :crisis_cell_visibility }

      it "returns all conversations for superadmin" do
        conversations = [public_conversation, private_conversation, crisis_cell_conversation]
        expect(described_class.visible_by(superadmin)).to match_array(conversations)
      end

      it "returns only visible conversations for regular user" do
        expect(described_class.visible_by(user)).to include(public_conversation, private_conversation)
        expect(described_class.visible_by(user)).not_to include(crisis_cell_conversation)
      end
    end
  end

  describe "#last_message" do
    let(:conversation) { create :conversation }

    context "when conversation has messages" do
      before do
        # Create messages directly associated with the conversation
        create :message, conversation: conversation, created_at: 1.day.ago
        create :message, conversation: conversation, created_at: Time.current
      end

      it "returns the most recent message" do
        expect(conversation.messages.count).to eq(2)
        expect(conversation.last_message.created_at).to be_within(1.second).of(Time.current)
      end
    end

    context "when conversation has no messages" do
      it "returns nil" do
        expect(conversation.last_message).to be(nil)
      end
    end
  end
end
