require "rails_helper"

# Bukti TRANSACTION / ROLLBACK.
RSpec.describe Orders::PlaceOrder do
  let(:seller) { create_developer(name: "seller") }
  let(:buyer) { create_developer(name: "buyer") }
  let!(:coffee) { seller.products.create!(name: "Kopi", price: 85_000, stock: 10) }
  let!(:tea) { seller.products.create!(name: "Teh", price: 30_000, stock: 1) }

  it "creates the order, its items and reduces stock in one transaction" do
    order = described_class.call(api_developer: buyer,
                                 items: [{ product_id: coffee.id, quantity: 2 },
                                         { product_id: tea.id, quantity: 1 }])

    expect(order).to be_persisted
    expect(order.total).to eq(2 * 85_000 + 30_000)
    expect(order.order_items.count).to eq(2)
    expect(coffee.reload.stock).to eq(8)
    expect(tea.reload.stock).to eq(0)
  end

  it "merges duplicate product lines" do
    order = described_class.call(api_developer: buyer,
                                 items: [{ product_id: coffee.id, quantity: 1 },
                                         { product_id: coffee.id, quantity: 2 }])

    expect(order.order_items.sole.quantity).to eq(3)
  end

  it "ROLLS BACK everything when a later item has insufficient stock" do
    # Kopi diproses dulu (stok sempat berkurang), lalu Teh gagal.
    expect do
      described_class.call(api_developer: buyer,
                           items: [{ product_id: coffee.id, quantity: 3 },
                                   { product_id: tea.id, quantity: 5 }])
    end.to raise_error(described_class::InsufficientStock)

    expect(coffee.reload.stock).to eq(10) # stok kopi kembali seperti semula
    expect(tea.reload.stock).to eq(1)
    expect(Order.count).to eq(0)          # order tidak tersimpan
    expect(OrderItem.count).to eq(0)      # item tidak tersimpan
  end

  it "rolls back when one product does not exist" do
    expect do
      described_class.call(api_developer: buyer,
                           items: [{ product_id: coffee.id, quantity: 1 },
                                   { product_id: 999_999_999, quantity: 1 }])
    end.to raise_error(ActiveRecord::RecordNotFound)

    expect(coffee.reload.stock).to eq(10)
    expect(Order.count).to eq(0)
  end

  it "rejects empty or invalid items without touching the database" do
    expect { described_class.call(api_developer: buyer, items: []) }
      .to raise_error(described_class::InvalidItems)
    expect { described_class.call(api_developer: buyer, items: [{ product_id: coffee.id, quantity: 0 }]) }
      .to raise_error(described_class::InvalidItems)
    expect(Order.count).to eq(0)
  end
end

RSpec.describe Orders::CancelOrder do
  let(:seller) { create_developer(name: "seller") }
  let(:buyer) { create_developer(name: "buyer") }
  let!(:coffee) { seller.products.create!(name: "Kopi", price: 85_000, stock: 10) }
  let(:order) do
    Orders::PlaceOrder.call(api_developer: buyer, items: [{ product_id: coffee.id, quantity: 4 }])
  end

  it "cancels the order and returns the stock" do
    described_class.call(order: order)

    expect(order.reload).to be_cancelled
    expect(coffee.reload.stock).to eq(10)
  end

  it "refuses to cancel twice and does not return stock twice" do
    described_class.call(order: order)

    expect { described_class.call(order: order) }.to raise_error(described_class::InvalidState)
    expect(coffee.reload.stock).to eq(10)
  end
end
