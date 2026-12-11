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

ActiveRecord::Schema[8.1].define(version: 2026_12_11_000002) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "api_developers", force: :cascade do |t|
    t.string "name", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_api_developers_on_name", unique: true
    t.check_constraint "char_length(name::text) >= 1 AND char_length(name::text) <= 100", name: "api_developers_name_length"
  end

  create_table "api_sessions", force: :cascade do |t|
    t.bigint "api_developer_id", null: false
    t.string "jti", null: false
    t.string "ip_address"
    t.datetime "expires_at", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["api_developer_id"], name: "index_api_sessions_on_api_developer_id"
    t.index ["expires_at"], name: "index_api_sessions_on_expires_at"
    t.index ["jti"], name: "index_api_sessions_on_jti", unique: true
  end

  add_foreign_key "api_sessions", "api_developers"
end
