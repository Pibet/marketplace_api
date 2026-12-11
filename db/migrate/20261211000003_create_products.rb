# Produk milik seorang developer (penjual). Aturan data dijaga di DUA tempat:
# validasi model (pesan error ramah) DAN constraint database (tidak bisa ditembus).
class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.references :api_developer, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.decimal :price, precision: 12, scale: 2, null: false
      t.integer :stock, null: false, default: 0

      t.timestamps
    end

    # Satu developer tidak boleh punya dua produk dengan nama sama.
    add_index :products, %i[api_developer_id name], unique: true

    add_check_constraint :products, "price >= 0", name: "products_price_non_negative"
    add_check_constraint :products, "stock >= 0", name: "products_stock_non_negative"
    add_check_constraint :products, "char_length(name) BETWEEN 1 AND 100",
                         name: "products_name_length"
  end
end
