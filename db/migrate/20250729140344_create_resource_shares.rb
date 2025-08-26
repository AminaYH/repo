class CreateResourceShares < ActiveRecord::Migration[7.2]
  def change
    create_table :resource_shares do |t|
      # Organization references
      t.references :source_organisation, null: false, foreign_key: { to_table: :organisations }
      t.references :target_organisation, foreign_key: { to_table: :organisations }

      # Polymorphic resource reference
      t.string :resource_type
      t.bigint :resource_id

      # Share scope and target
      t.string :share_scope, null: false
      t.string :share_target, null: false

      t.timestamps
    end

    # Add indexes for better query performance
    add_index :resource_shares, [:resource_type, :resource_id], name: 'index_resource_shares_on_resource'
    add_index :resource_shares, [:share_scope, :share_target], name: 'index_resource_shares_on_scope_and_target'
    add_index :resource_shares, [:source_organisation_id, :share_scope, :resource_type],
              name: 'index_resource_shares_on_source_scope_and_type'
    add_index :resource_shares, [:resource_type, :target_organisation_id],
              name: 'index_resource_shares_on_type_and_target'

    # Add composite index for finding all shares for a specific resource
    add_index :resource_shares, [:resource_type, :resource_id, :target_organisation_id],
              name: 'index_resource_shares_on_resource_and_target'
  end
end
