class AddIsolatedDemos < ActiveRecord::Migration[8.1]
  def change
    add_column :organizations, :demo_expires_at, :datetime
    add_index :organizations, :demo_expires_at
    add_reference :users, :demo_organization, foreign_key: { to_table: :organizations }
  end
end
