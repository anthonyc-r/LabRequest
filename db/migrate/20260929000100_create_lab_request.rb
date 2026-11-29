class CreateLabRequest < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :microsoft_uid, null: false
      t.string :name, null: false
      t.string :email, null: false
      t.timestamps
    end
    add_index :users, :microsoft_uid, unique: true
    create_table :organizations do |t|
      t.string :name, null: false
      t.string :time_zone, null: false, default: "London"
      t.timestamps
    end
    create_table :memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :organization, null: false, foreign_key: true
      t.string :role, null: false
      t.timestamps
    end
    add_index :memberships, [ :organization_id, :user_id ], unique: true
    add_check_constraint :memberships, "role IN ('teacher', 'technician')", name: 'membership_role'
    create_table :invitations do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :email, null: false
      t.string :role, null: false
      t.string :token_digest, null: false
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.timestamps
    end
    add_index :invitations, :token_digest, unique: true
    create_table :equipment do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.string :category, null: false, default: 'General'
      t.string :location
      t.integer :quantity, null: false, default: 0
      t.integer :preparation_minutes, null: false, default: 0
      t.text :notes
      t.boolean :archived, null: false, default: false
      t.timestamps
    end
    add_check_constraint :equipment, "quantity >= 0 AND preparation_minutes >= 0", name: 'equipment_nonnegative'
    create_table :equipment_requests do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.string :room, null: false
      t.string :class_name
      t.datetime :starts_at, null: false
      t.datetime :ends_at, null: false
      t.string :status, null: false, default: 'pending'
      t.text :notes
      t.text :decision_note
      t.references :reviewer, foreign_key: { to_table: :users }
      t.datetime :reviewed_at
      t.timestamps
    end
    add_index :equipment_requests, [ :organization_id, :starts_at ]
    add_check_constraint :equipment_requests, "ends_at > starts_at", name: 'request_time_order'
    add_check_constraint :equipment_requests, "status IN ('pending', 'approved', 'denied', 'cancelled')", name: 'request_status'
    create_table :request_items do |t|
      t.references :equipment_request, null: false, foreign_key: true
      t.references :equipment, null: false, foreign_key: true
      t.integer :quantity, null: false
      t.integer :preparation_minutes, null: false
      t.datetime :reserved_from, null: false
      t.timestamps
    end
    add_index :request_items, [ :equipment_request_id, :equipment_id ], unique: true
    add_check_constraint :request_items, "quantity > 0 AND preparation_minutes >= 0", name: 'request_item_positive'
  end
end
