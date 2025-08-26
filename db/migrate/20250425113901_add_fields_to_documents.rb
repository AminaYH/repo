class AddFieldsToDocuments < ActiveRecord::Migration[7.2]
  def change
    add_column :documents, :preview_url, :string
    add_column :documents, :folder_path, :string
  end
end
