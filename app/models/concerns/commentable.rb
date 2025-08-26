module Commentable
  extend ActiveSupport::Concern

  included { has_many :conversations, as: :commentable, dependent: :destroy }
end
