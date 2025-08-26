# frozen_string_literal: true

class AddSlugToDocumentationPages < ActiveRecord::Migration[6.0]
  def change
    add_column :documentation_pages, :slug, :string, null: false, default: "", limit: 255, comment: "Page slug"
  end
end
