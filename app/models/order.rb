class Order < ApplicationRecord
  belongs_to :api_developer
  has_many :order_items, dependent: :destroy
  has_many :products, through: :order_items

  enum :status, { placed: "placed", cancelled: "cancelled" }, validate: true

  validates :total, presence: true, numericality: { greater_than_or_equal_to: 0 }

  scope :recent, -> { order(created_at: :desc, id: :desc) }
end
