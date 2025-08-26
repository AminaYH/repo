class AddOrganisationIdToDocuments < ActiveRecord::Migration[7.2]
  def change
    add_reference :documents, :organisation, null: false, foreign_key: true
  end
end
