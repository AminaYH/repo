# == Schema Information
#
# Table name: messages
#
#  id              :integer          not null, primary key
#  user_id         :integer          not null
#  content         :text
#  conversation_id :integer          not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_messages_on_conversation_id  (conversation_id)
#  index_messages_on_user_id          (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (conversation_id => conversations.id)
#  fk_rails_...  (user_id => users.id)
#
# spec/models/message_spec.rb
require "rails_helper"

RSpec.describe Message, type: :model do
  subject(:message) { described_class.new }

  describe "associations" do
    it { expect(message).to belong_to(:user).optional }
    it { expect(message).to belong_to(:conversation) }
  end

  describe "validations" do
    it { expect(message).to validate_presence_of(:content) }
  end
end
