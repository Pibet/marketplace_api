require "rails_helper"

RSpec.describe ApiSession, type: :model do
  let(:developer) { create_developer }

  it "is active only before expires_at" do
    active = developer.api_sessions.create!(jti: SecureRandom.uuid, expires_at: 10.minutes.from_now)
    expired = developer.api_sessions.create!(jti: SecureRandom.uuid, expires_at: 1.minute.ago)

    expect(active).to be_active
    expect(expired).not_to be_active
    expect(described_class.active).to contain_exactly(active)
  end

  it "requires a unique jti" do
    jti = SecureRandom.uuid
    developer.api_sessions.create!(jti: jti, expires_at: 10.minutes.from_now)

    expect(developer.api_sessions.new(jti: jti, expires_at: 10.minutes.from_now)).not_to be_valid
  end

  it "is deleted together with its developer" do
    developer.api_sessions.create!(jti: SecureRandom.uuid, expires_at: 10.minutes.from_now)

    expect { developer.destroy }.to change(described_class, :count).by(-1)
  end
end
