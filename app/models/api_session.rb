class ApiSession < ApplicationRecord
  belongs_to :api_developer

  validates :jti, presence: true, uniqueness: true
  validates :expires_at, presence: true

  scope :active, -> { where("expires_at > ?", Time.current) }
  scope :recent, -> { order(created_at: :desc, id: :desc) }

  def active?
    expires_at > Time.current
  end
end
