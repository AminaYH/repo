# frozen_string_literal: true

class CreateDocumentationPages < ActiveRecord::Migration[6.0]
  def change
    create_table :documentation_pages do |t|
      t.string :title, null: false, default: "Sans titre", limit: 255, comment: "Page title"
      t.integer :position, null: false, default: 0, comment: "Page position in the documentation"
      t.references :parent_page,
                   null: true,
                   foreign_key: {to_table: "documentation_pages"},
                   index: true,
                   comment: "Parent page"
      t.string :roles, null: false, default: [:admin], array: true, comment: "List of roles that can access this page"
      t.string :view_path, null: false, comment: "Path to the view file"

      t.timestamps
    end
  end
end
