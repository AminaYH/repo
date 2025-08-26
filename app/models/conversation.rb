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

class Conversation < ApplicationRecord
  belongs_to :context, optional: true
  belongs_to :user, optional: true
  belongs_to :crisis_cell, optional: true
  belongs_to :commentable, polymorphic: true

  has_many :messages, dependent: :destroy

  delegate :organisation, to: :context

  scope :visible_by,
        lambda { |user|
          if user.superadmin?
            all
          else
            # For public conversations (visible to all)
            public_conversations = where visibility: "public"

            # For private conversations (visible only to owner)
            private_conversations = where visibility: "private", user: user

            # For crisis cell conversations (visible to users with the same crisis cell)
            crisis_cell_conversations = where(visibility: "crisis_cell")
                                        .where("crisis_cell_id IN (?)", user.crisis_cells.pluck(:id))

            # Combine all cases with OR
            public_conversations.or(private_conversations).or(crisis_cell_conversations)
          end
        } # crisis_cell: user.crisis_cells

  def last_message
    messages.order(created_at: :desc).first
  end
end
