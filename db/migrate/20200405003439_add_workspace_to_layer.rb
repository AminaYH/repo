# frozen_string_literal: true

class AddWorkspaceToLayer < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :workspace, :string
  end
end
