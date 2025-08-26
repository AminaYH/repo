class AddChildToOrganisations < ActiveRecord::Migration[7.2]
  def change
    add_column :organisations, :parent_id, :integer, null: true
    add_foreign_key :organisations, :organisations, column: :parent_id
    add_column :organisations, :filter, :string, null: true
    Organisation.all.find_each { |organisation| LayerManager.refresh_tegola_workspace organisation.workspace }
  end
end
