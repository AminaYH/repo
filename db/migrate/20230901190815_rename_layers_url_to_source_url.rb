# frozen_string_literal: true

class RenameLayersUrlToSourceUrl < ActiveRecord::Migration[7.0]
  def change
    rename_column :layers, :url, :source_url
  end
end
