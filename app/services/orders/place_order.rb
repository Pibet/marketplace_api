module Orders
  # Membuat order dan mengurangi stok dalam SATU transaksi database.
  # Prinsipnya "semua berhasil atau batal semua": kalau satu item gagal
  # (misalnya stok kurang), order, item, dan pengurangan stok yang sudah
  # terjadi akan di-ROLLBACK otomatis.
  class PlaceOrder
    class InvalidItems < StandardError; end

    class InsufficientStock < StandardError
      attr_reader :product_id, :requested, :available

      def initialize(product_id:, requested:, available:)
        @product_id = product_id
        @requested = requested
        @available = available
        super("Insufficient stock for product #{product_id}")
      end
    end

    def self.call(api_developer:, items:)
      new(api_developer: api_developer, items: items).call
    end

    def initialize(api_developer:, items:)
      @api_developer = api_developer
      @items = normalize(items)
    end

    def call
      raise InvalidItems, "Order needs at least one item" if @items.empty?

      Order.transaction do
        order = @api_developer.orders.create!(status: "placed", total: 0)

        # Kunci baris produk (SELECT ... FOR UPDATE) agar dua order bersamaan
        # tidak menjual stok yang sama. Urut id untuk mencegah deadlock.
        products = Product.where(id: @items.keys).order(:id).lock.index_by(&:id)
        missing = @items.keys - products.keys
        raise ActiveRecord::RecordNotFound.new("Product not found", "Product") if missing.any?

        total = 0
        # Item diproses satu per satu: stok item pertama sudah berkurang
        # sebelum item berikutnya dicek. Jika item berikutnya gagal,
        # rollback mengembalikan stok item pertama.
        @items.each do |product_id, quantity|
          product = products.fetch(product_id)

          if product.stock < quantity
            raise InsufficientStock.new(product_id: product.id, requested: quantity,
                                        available: product.stock)
          end

          product.update!(stock: product.stock - quantity)
          order.order_items.create!(product: product, quantity: quantity,
                                    unit_price: product.price)
          total += product.price * quantity
        end

        order.update!(total: total)
        order
      end
    end

    private

    # Mengubah [{product_id:, quantity:}, ...] menjadi { product_id => total_quantity }.
    def normalize(items)
      Array(items).each_with_object({}) do |item, acc|
        product_id = Integer(item[:product_id] || item["product_id"], exception: false)
        quantity = Integer(item[:quantity] || item["quantity"], exception: false)

        unless product_id&.positive? && quantity&.positive?
          raise InvalidItems, "Each item needs a positive integer product_id and quantity"
        end

        acc[product_id] = acc.fetch(product_id, 0) + quantity
      end
    end
  end
end
