require "rails_helper"

RSpec.describe JsonWebToken do
  let(:claims) { { sub: "1", typ: "developer", jti: SecureRandom.uuid, session_id: 1 } }

  it "encodes and decodes a valid token" do
    token = described_class.encode(claims, exp: 5.minutes.from_now)

    expect(described_class.decode(token)[:sub]).to eq("1")
  end

  it "rejects an expired token" do
    token = described_class.encode(claims, exp: 1.minute.ago)

    expect { described_class.decode(token) }.to raise_error(described_class::DecodeError)
  end

  it "rejects a token whose payload was modified" do
    header, _payload, signature = described_class.encode(claims, exp: 5.minutes.from_now).split(".")
    forged_payload = Base64.urlsafe_encode64(claims.merge(sub: "999").to_json, padding: false)

    expect do
      described_class.decode([header, forged_payload, signature].join("."))
    end.to raise_error(described_class::DecodeError)
  end

  it "rejects a token signed with a different secret" do
    payload = claims.merge(iat: Time.current.to_i, exp: 5.minutes.from_now.to_i,
                           iss: described_class::ISSUER, aud: described_class::AUDIENCE)
    token = JWT.encode(payload, "another-secret-that-is-long-enough-for-hs256", "HS256")

    expect { described_class.decode(token) }.to raise_error(described_class::DecodeError)
  end

  it "rejects a token with the wrong audience" do
    payload = claims.merge(iat: Time.current.to_i, exp: 5.minutes.from_now.to_i,
                           iss: described_class::ISSUER, aud: "someone-else")
    token = JWT.encode(payload, described_class.secret_key, "HS256")

    expect { described_class.decode(token) }.to raise_error(described_class::DecodeError)
  end

  it "rejects a token that misses a required claim" do
    token = described_class.encode(claims.except(:session_id), exp: 5.minutes.from_now)

    expect { described_class.decode(token) }.to raise_error(described_class::DecodeError)
  end
end
