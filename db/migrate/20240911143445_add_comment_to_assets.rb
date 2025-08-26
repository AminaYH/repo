# frozen_string_literal: true

class AddCommentToAssets < ActiveRecord::Migration[7.1]
  def change
    add_column :assets, :comment, :text
  end
end
