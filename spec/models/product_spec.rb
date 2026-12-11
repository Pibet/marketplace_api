require "rails_helper"

RSpec.describe Product, type: :model do
  let(:developer) { create_developer }

  def build_product(**attrs)
    developer.products.new({ name: "Kopi", price: 10_000, stock: 5 }.merge(attrs))
  end

  it "is valid with name, price and stock" do
    expect(build_product).to be_valid
  end

  it "rejects a negative price and negative stock" do
    product = build_product(price: -1, stock: -1)

    expect(product).not_to be_valid
    expect(product.errors.attribute_names).to include(:price, :stock)
  end

  it "rejects a non-integer stock and a blank name" do
    product = build_product(stock: 1.5, name: " ")

    expect(product).not_to be_valid
    expect(product.errors.attribute_names).to include(:stock, :name)
  end

  it "rejects the same name twice for one developer but allows it for another" do
    build_product.save!

    expect(build_product).not_to be_valid
    expect(create_developer.products.new(name: "Kopi", price: 1, stock: 1)).to be_valid
  end

  describe "database constraints (cannot be bypassed by skipping validations)" do
    let!(:product) { build_product.tap(&:save!) }

    it "blocks a negative price with a CHECK constraint" do
      expect do
        described_class.transaction(requires_new: true) { product.update_column(:price, -5) }
      end.to raise_error(ActiveRecord::CheckViolation)
    end

    it "blocks a negative stock with a CHECK constraint" do
      expect do
        described_class.transaction(requires_new: true) { product.update_column(:stock, -1) }
      end.to raise_error(ActiveRecord::CheckViolation)
    end

    it "blocks a product without an owner (NOT NULL / foreign key)" do
      expect do
        described_class.transaction(requires_new: true) { product.update_column(:api_developer_id, nil) }
      end.to raise_error(ActiveRecord::NotNullViolation)
    end
  end

  it "cannot be destroyed while used by an order" do
    product = build_product.tap(&:save!)
    Orders::PlaceOrder.call(api_developer: create_developer,
                            items: [{ product_id: product.id, quantity: 1 }])

    expect(product.destroy).to be(false)
    expect(described_class.exists?(product.id)).to be(true)
  end
end
