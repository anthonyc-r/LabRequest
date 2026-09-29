# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_09_29_000300) do
  create_table "equipment", force: :cascade do |t|
    t.boolean "archived", default: false, null: false
    t.string "category", default: "General", null: false
    t.datetime "created_at", null: false
    t.string "location"
    t.string "name", null: false
    t.text "notes"
    t.integer "organization_id", null: false
    t.integer "preparation_minutes", default: 0, null: false
    t.integer "quantity", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_equipment_on_organization_id"
    t.check_constraint "quantity >= 0 AND preparation_minutes >= 0", name: "equipment_nonnegative"
  end

  create_table "equipment_requests", force: :cascade do |t|
    t.string "class_name"
    t.datetime "created_at", null: false
    t.text "decision_note"
    t.datetime "ends_at", null: false
    t.text "notes"
    t.integer "organization_id", null: false
    t.datetime "reviewed_at"
    t.integer "reviewer_id"
    t.string "room", null: false
    t.datetime "starts_at", null: false
    t.string "status", default: "pending", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["organization_id", "starts_at"], name: "index_equipment_requests_on_organization_id_and_starts_at"
    t.index ["organization_id"], name: "index_equipment_requests_on_organization_id"
    t.index ["reviewer_id"], name: "index_equipment_requests_on_reviewer_id"
    t.index ["user_id"], name: "index_equipment_requests_on_user_id"
    t.check_constraint "ends_at > starts_at", name: "request_time_order"
    t.check_constraint "status IN ('pending', 'approved', 'denied', 'cancelled')", name: "request_status"
  end

  create_table "invitations", force: :cascade do |t|
    t.datetime "accepted_at"
    t.datetime "created_at", null: false
    t.string "email"
    t.datetime "expires_at", null: false
    t.integer "organization_id", null: false
    t.string "role", null: false
    t.string "token_digest", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_invitations_on_organization_id"
    t.index ["token_digest"], name: "index_invitations_on_token_digest", unique: true
  end

  create_table "memberships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "organization_id", null: false
    t.string "role", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["organization_id", "user_id"], name: "index_memberships_on_organization_id_and_user_id", unique: true
    t.index ["organization_id"], name: "index_memberships_on_organization_id"
    t.index ["user_id"], name: "index_memberships_on_user_id"
    t.check_constraint "role IN ('teacher', 'technician')", name: "membership_role"
  end

  create_table "organizations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "demo_expires_at"
    t.string "name", null: false
    t.string "time_zone", default: "London", null: false
    t.datetime "updated_at", null: false
    t.index ["demo_expires_at"], name: "index_organizations_on_demo_expires_at"
  end

  create_table "request_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "equipment_id", null: false
    t.integer "equipment_request_id", null: false
    t.integer "preparation_minutes", null: false
    t.integer "quantity", null: false
    t.datetime "reserved_from", null: false
    t.datetime "updated_at", null: false
    t.index ["equipment_id"], name: "index_request_items_on_equipment_id"
    t.index ["equipment_request_id", "equipment_id"], name: "index_request_items_on_equipment_request_id_and_equipment_id", unique: true
    t.index ["equipment_request_id"], name: "index_request_items_on_equipment_request_id"
    t.check_constraint "quantity > 0 AND preparation_minutes >= 0", name: "request_item_positive"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "demo_organization_id"
    t.string "email", null: false
    t.string "microsoft_uid", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["demo_organization_id"], name: "index_users_on_demo_organization_id"
    t.index ["microsoft_uid"], name: "index_users_on_microsoft_uid", unique: true
  end

  add_foreign_key "equipment", "organizations"
  add_foreign_key "equipment_requests", "organizations"
  add_foreign_key "equipment_requests", "users"
  add_foreign_key "equipment_requests", "users", column: "reviewer_id"
  add_foreign_key "invitations", "organizations"
  add_foreign_key "memberships", "organizations"
  add_foreign_key "memberships", "users"
  add_foreign_key "request_items", "equipment"
  add_foreign_key "request_items", "equipment_requests"
  add_foreign_key "users", "organizations", column: "demo_organization_id"
end
