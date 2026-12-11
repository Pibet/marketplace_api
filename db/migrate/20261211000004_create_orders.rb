class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.references :api_developer, null: false, foreign_key: true
      t.string :status, null: false, default: "placed"
      t.decimal :total, precision: 12, scale: 2, null: false, default: 0

      t.timestamps
    end

    add_index :orders, %i[api_developer_id created_at]
    add_check_constraint :orders, "status IN ('placed', 'cancelled')", name: "orders_status_valid"
    add_check_constraint :orders, "total >= 0", name: "orders_total_non_negative"
  end
end
