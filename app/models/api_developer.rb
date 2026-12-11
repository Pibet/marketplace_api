class ApiDeveloper < ApplicationRecord
  has_secure_password

  has_many :api_sessions, dependent: :destroy
  has_many :products, dependent: :restrict_with_error
  has_many :orders, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, uniqueness: true, length: { maximum: 100 }
  validates :password, length: { minimum: 15 }, allow_nil: true
end
