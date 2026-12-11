require "swagger_helper"

RSpec.describe "Products API", type: :request do
  let!(:developer) { create_developer(name: "seller_a") }
  let!(:other_developer) { create_developer(name: "seller_b") }
  let(:token) { issue_token_for(developer).first }
  let(:Authorization) { "Bearer #{token}" }

  let!(:product) { developer.products.create!(name: "Kopi Arabika", price: 85_000, stock: 10) }
  let!(:other_product) { other_developer.products.create!(name: "Teh Hijau", price: 30_000, stock: 5) }

  path "/api/v1/products" do
    get "List my products" do
      tags "Products"
      produces "application/json"
      security [bearer_auth: []]
      parameter name: :page, in: :query, type: :integer, required: false
      parameter name: :per_page, in: :query, type: :integer, required: false

      let(:page) { 1 }
      let(:per_page) { 20 }

      response "200", "Only products owned by the current developer" do
        schema "$ref" => "#/components/schemas/ProductList"

        run_test! do
          ids = json_body["data"].map { |p| p["id"] }
          expect(ids).to include(product.id)
          expect(ids).not_to include(other_product.id)
        end
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid" }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end

    post "Create a product" do
      tags "Products"
      consumes "application/json"
      produces "application/json"
      security [bearer_auth: []]
      parameter name: :payload, in: :body, required: true,
                schema: { "$ref" => "#/components/schemas/ProductInput" }

      response "201", "Product created and owned by the current developer" do
        let(:payload) do
          { product: { name: "Gula Aren", description: "500ml", price: 42_500, stock: 7,
                       api_developer_id: other_developer.id } } # dicoba dipalsukan
        end

        schema "$ref" => "#/components/schemas/Product"
        run_test! do
          expect(json_body["api_developer_id"]).to eq(developer.id)
          expect(json_body["price"]).to eq("42500.00")
        end
      end

      response "422", "Validation failed" do
        let(:payload) { { product: { name: "", price: -1, stock: 1 } } }

        schema "$ref" => "#/components/schemas/Error"
        run_test! do
          expect(json_body.dig("error", "code")).to eq("validation_failed")
          expect(json_body.dig("error", "details").keys).to include("name", "price")
        end
      end

      response "400", "Missing product parameter" do
        let(:payload) { { name: "No wrapper" } }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid" }
        let(:payload) { { product: { name: "X", price: 1, stock: 1 } } }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end
  end

  path "/api/v1/products/{id}" do
    parameter name: :id, in: :path, type: :integer

    get "Show my product" do
      tags "Products"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Product found" do
        let(:id) { product.id }

        schema "$ref" => "#/components/schemas/Product"
        run_test!
      end

      response "404", "Product of another developer is not visible" do
        let(:id) { other_product.id }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(json_body.dig("error", "code")).to eq("not_found") }
      end
    end

    patch "Update my product" do
      tags "Products"
      consumes "application/json"
      produces "application/json"
      security [bearer_auth: []]
      parameter name: :payload, in: :body, required: true,
                schema: { "$ref" => "#/components/schemas/ProductInput" }

      response "200", "Product updated" do
        let(:id) { product.id }
        let(:payload) { { product: { price: 90_000, stock: 12 } } }

        schema "$ref" => "#/components/schemas/Product"
        run_test! do
          expect(product.reload.price).to eq(90_000)
          expect(product.stock).to eq(12)
        end
      end

      response "422", "Validation failed" do
        let(:id) { product.id }
        let(:payload) { { product: { stock: -3 } } }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(product.reload.stock).to eq(10) }
      end

      response "404", "Cannot update another developer's product" do
        let(:id) { other_product.id }
        let(:payload) { { product: { price: 1 } } }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(other_product.reload.price).to eq(30_000) }
      end
    end

    delete "Delete my product" do
      tags "Products"
      produces "application/json"
      security [bearer_auth: []]

      response "204", "Product deleted" do
        let(:id) { product.id }

        run_test! { expect(Product.exists?(product.id)).to be(false) }
      end

      response "404", "Cannot delete another developer's product" do
        let(:id) { other_product.id }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(Product.exists?(other_product.id)).to be(true) }
      end

      response "409", "Product is used by an order" do
        let(:id) { product.id }

        before do
          Orders::PlaceOrder.call(api_developer: other_developer,
                                  items: [{ product_id: product.id, quantity: 1 }])
        end

        schema "$ref" => "#/components/schemas/Error"
        run_test! do
          expect(json_body.dig("error", "code")).to eq("conflict")
          expect(Product.exists?(product.id)).to be(true)
        end
      end
    end
  end
end
