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

ActiveRecord::Schema[8.1].define(version: 2026_12_11_000005) do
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

  create_table "order_items", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "product_id", null: false
    t.integer "quantity", null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id", "product_id"], name: "index_order_items_on_order_id_and_product_id", unique: true
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["product_id"], name: "index_order_items_on_product_id"
    t.check_constraint "quantity > 0", name: "order_items_quantity_positive"
    t.check_constraint "unit_price >= 0::numeric", name: "order_items_unit_price_non_negative"
  end

  create_table "orders", force: :cascade do |t|
    t.bigint "api_developer_id", null: false
    t.string "status", default: "placed", null: false
    t.decimal "total", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["api_developer_id", "created_at"], name: "index_orders_on_api_developer_id_and_created_at"
    t.index ["api_developer_id"], name: "index_orders_on_api_developer_id"
    t.check_constraint "status::text = ANY (ARRAY['placed'::character varying, 'cancelled'::character varying]::text[])", name: "orders_status_valid"
    t.check_constraint "total >= 0::numeric", name: "orders_total_non_negative"
  end

  create_table "products", force: :cascade do |t|
    t.bigint "api_developer_id", null: false
    t.string "name", null: false
    t.text "description"
    t.decimal "price", precision: 12, scale: 2, null: false
    t.integer "stock", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["api_developer_id", "name"], name: "index_products_on_api_developer_id_and_name", unique: true
    t.index ["api_developer_id"], name: "index_products_on_api_developer_id"
    t.check_constraint "char_length(name::text) >= 1 AND char_length(name::text) <= 100", name: "products_name_length"
    t.check_constraint "price >= 0::numeric", name: "products_price_non_negative"
    t.check_constraint "stock >= 0", name: "products_stock_non_negative"
  end

  add_foreign_key "api_sessions", "api_developers"
  add_foreign_key "order_items", "orders", on_delete: :cascade
  add_foreign_key "order_items", "products"
  add_foreign_key "orders", "api_developers"
  add_foreign_key "products", "api_developers"
end
