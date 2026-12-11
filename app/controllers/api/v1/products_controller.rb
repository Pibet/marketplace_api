module Api
  module V1
    # CRUD produk. Setiap developer HANYA bisa melihat/mengubah/menghapus
    # produknya sendiri (object ownership).
    class ProductsController < ApplicationController
      before_action :authenticate_api_developer!
      before_action :set_product, only: %i[show update destroy]

      MAX_PER_PAGE = 100

      # GET /api/v1/products?page=1&per_page=20
      def index
        page = [params.fetch(:page, 1).to_i, 1].max
        per_page = params.fetch(:per_page, 20).to_i.clamp(1, MAX_PER_PAGE)
        scope = current_api_developer.products.recent

        render json: {
          data: scope.offset((page - 1) * per_page).limit(per_page).map { |p| product_json(p) },
          meta: { page: page, per_page: per_page, total: scope.count }
        }
      end

      # GET /api/v1/products/:id
      def show
        render json: product_json(@product)
      end

      # POST /api/v1/products
      def create
        product = current_api_developer.products.create!(product_params)
        render json: product_json(product), status: :created
      end

      # PATCH/PUT /api/v1/products/:id
      def update
        @product.update!(product_params)
        render json: product_json(@product)
      end

      # DELETE /api/v1/products/:id
      def destroy
        return head :no_content if @product.destroy

        raise ApiErrorHandling::ApiError.new(
          status: 409, code: "conflict",
          message: "Product is used by existing orders",
          details: @product.errors.to_hash
        )
      end

      private

      # Kunci ownership: cari lewat relasi current_api_developer.products,
      # BUKAN Product.find. Produk milik orang lain => 404.
      def set_product
        @product = current_api_developer.products.find(params[:id])
      end

      # Hanya field ini yang boleh diisi klien (api_developer_id TIDAK bisa dipalsukan).
      def product_params
        params.expect(product: %i[name description price stock])
      end
    end
  end
end
