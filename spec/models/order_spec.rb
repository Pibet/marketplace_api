require "rails_helper"

RSpec.describe Order, type: :model do
  let(:developer) { create_developer }

  it "only allows the statuses placed and cancelled" do
    expect(developer.orders.new(status: "placed", total: 0)).to be_valid
    expect(developer.orders.new(status: "shipped", total: 0)).not_to be_valid
  end

  it "rejects an unknown status at the database level" do
    order = developer.orders.create!(status: "placed", total: 0)

    expect do
      described_class.transaction(requires_new: true) do
        described_class.where(id: order.id).update_all("status = 'shipped'")
      end
    end.to raise_error(ActiveRecord::CheckViolation)
  end

  it "rejects a negative total" do
    expect(developer.orders.new(status: "placed", total: -1)).not_to be_valid
  end
end

RSpec.describe OrderItem, type: :model do
  let(:developer) { create_developer }
  let(:product) { developer.products.create!(name: "Teh", price: 2_500, stock: 10) }
  let(:order) { developer.orders.create!(status: "placed", total: 0) }

  it "calculates the subtotal" do
    item = order.order_items.new(product: product, quantity: 3, unit_price: 2_500)

    expect(item.subtotal).to eq(7_500)
  end

  it "requires a positive quantity" do
    expect(order.order_items.new(product: product, quantity: 0, unit_price: 1)).not_to be_valid
  end

  it "blocks quantity 0 at the database level" do
    item = order.order_items.create!(product: product, quantity: 1, unit_price: 1)

    expect do
      described_class.transaction(requires_new: true) { item.update_column(:quantity, 0) }
    end.to raise_error(ActiveRecord::CheckViolation)
  end

  it "does not allow the same product twice in one order" do
    order.order_items.create!(product: product, quantity: 1, unit_price: 1)

    expect(order.order_items.new(product: product, quantity: 1, unit_price: 1)).not_to be_valid
  end
end
