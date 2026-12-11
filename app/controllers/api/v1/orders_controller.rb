module Api
  module V1
    # Pesanan. Developer boleh membeli produk siapa pun (marketplace),
    # tetapi hanya bisa melihat dan membatalkan order MILIKNYA sendiri.
    class OrdersController < ApplicationController
      before_action :authenticate_api_developer!
      before_action :set_order, only: %i[show cancel]

      # GET /api/v1/orders
      def index
        orders = current_api_developer.orders.recent.includes(order_items: :product)
        render json: orders.map { |o| order_json(o) }
      end

      # GET /api/v1/orders/:id
      def show
        render json: order_json(@order)
      end

      # POST /api/v1/orders  (transaksi: buat order + kurangi stok)
      def create
        permitted = params.expect(order: [items: [%i[product_id quantity]]])
        order = Orders::PlaceOrder.call(api_developer: current_api_developer,
                                        items: permitted[:items])
        render json: order_json(order.reload), status: :created
      end

      # PATCH /api/v1/orders/:id/cancel  (transaksi: batalkan + kembalikan stok)
      def cancel
        Orders::CancelOrder.call(order: @order)
        render json: order_json(@order.reload)
      end

      private

      def set_order
        @order = current_api_developer.orders.includes(order_items: :product).find(params[:id])
      end
    end
  end
end
