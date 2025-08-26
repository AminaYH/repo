class AddTitleToDocuments < ActiveRecord::Migration[7.2]
  def change
    add_column :documents, :title, :string
  end
end
