module Orders
  # Membatalkan order dan mengembalikan stok, juga dalam satu transaksi.
  class CancelOrder
    class InvalidState < StandardError; end

    def self.call(order:)
      order.with_lock do
        raise InvalidState, "Only placed orders can be cancelled" unless order.placed?

        order.order_items.order(:product_id).each do |item|
          product = Product.lock.find(item.product_id)
          product.update!(stock: product.stock + item.quantity)
        end

        order.update!(status: "cancelled")
      end

      order
    end
  end
end
