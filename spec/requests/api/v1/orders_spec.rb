require "swagger_helper"

RSpec.describe "Orders API", type: :request do
  let!(:seller) { create_developer(name: "seller") }
  let!(:buyer) { create_developer(name: "buyer") }
  let!(:stranger) { create_developer(name: "stranger") }
  let(:token) { issue_token_for(buyer).first }
  let(:Authorization) { "Bearer #{token}" }

  let!(:coffee) { seller.products.create!(name: "Kopi", price: 85_000, stock: 10) }
  let!(:tea) { seller.products.create!(name: "Teh", price: 30_000, stock: 1) }

  let(:existing_order) do
    Orders::PlaceOrder.call(api_developer: buyer, items: [{ product_id: coffee.id, quantity: 2 }])
  end
  let(:stranger_order) do
    Orders::PlaceOrder.call(api_developer: stranger, items: [{ product_id: coffee.id, quantity: 1 }])
  end

  path "/api/v1/orders" do
    get "List my orders" do
      tags "Orders"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Only the current developer's orders" do
        before { existing_order && stranger_order }

        schema type: :array, items: { "$ref" => "#/components/schemas/Order" }
        run_test! { expect(json_body.map { |o| o["id"] }).to eq([existing_order.id]) }
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid" }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end

    post "Place an order (transaction)" do
      tags "Orders"
      description "Membuat order dan mengurangi stok dalam satu transaksi. " \
                  "Jika salah satu item gagal, semua perubahan di-rollback."
      consumes "application/json"
      produces "application/json"
      security [bearer_auth: []]
      parameter name: :payload, in: :body, required: true,
                schema: { "$ref" => "#/components/schemas/OrderInput" }

      response "201", "Order placed and stock reduced" do
        let(:payload) do
          { order: { items: [{ product_id: coffee.id, quantity: 2 },
                             { product_id: tea.id, quantity: 1 }] } }
        end

        schema "$ref" => "#/components/schemas/Order"
        run_test! do
          expect(json_body["total"]).to eq("200000.00")
          expect(coffee.reload.stock).to eq(8)
          expect(tea.reload.stock).to eq(0)
        end
      end

      response "422", "Insufficient stock - everything rolled back" do
        let(:payload) do
          { order: { items: [{ product_id: coffee.id, quantity: 3 },
                             { product_id: tea.id, quantity: 5 }] } }
        end

        schema "$ref" => "#/components/schemas/Error"
        run_test! do
          expect(json_body.dig("error", "code")).to eq("insufficient_stock")
          expect(json_body.dig("error", "details", "product_id")).to eq(tea.id)
          expect(coffee.reload.stock).to eq(10) # ROLLBACK: stok kopi tidak berubah
          expect(Order.where(api_developer: buyer)).to be_empty
        end
      end

      response "422", "Invalid items" do
        let(:payload) { { order: { items: [{ product_id: coffee.id, quantity: 0 }] } } }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(json_body.dig("error", "code")).to eq("invalid_items") }
      end

      response "404", "Unknown product - rolled back" do
        let(:payload) do
          { order: { items: [{ product_id: coffee.id, quantity: 1 },
                             { product_id: 999_999_999, quantity: 1 }] } }
        end

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(coffee.reload.stock).to eq(10) }
      end
    end
  end

  path "/api/v1/orders/{id}" do
    parameter name: :id, in: :path, type: :integer

    get "Show my order" do
      tags "Orders"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Order found" do
        let(:id) { existing_order.id }

        schema "$ref" => "#/components/schemas/Order"
        run_test! { expect(json_body["items"].first["product_name"]).to eq("Kopi") }
      end

      response "404", "Order of another developer is hidden" do
        let(:id) { stranger_order.id }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end
  end

  path "/api/v1/orders/{id}/cancel" do
    parameter name: :id, in: :path, type: :integer

    patch "Cancel my order (transaction)" do
      tags "Orders"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Order cancelled and stock returned" do
        let(:id) { existing_order.id }

        schema "$ref" => "#/components/schemas/Order"
        run_test! do
          expect(json_body["status"]).to eq("cancelled")
          expect(coffee.reload.stock).to eq(10)
        end
      end

      response "409", "Order already cancelled" do
        let(:id) { existing_order.id }

        before { Orders::CancelOrder.call(order: existing_order) }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(json_body.dig("error", "code")).to eq("invalid_state") }
      end

      response "404", "Cannot cancel another developer's order" do
        let(:id) { stranger_order.id }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(stranger_order.reload).to be_placed }
      end
    end
  end
end
