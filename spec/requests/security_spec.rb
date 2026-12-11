require "rails_helper"

# Skenario keamanan dari "Acceptance checklist" + "Practice exercises" di modul.
RSpec.describe "Security scenarios", type: :request do
  let!(:alice) { create_developer(name: "alice") }
  let!(:bob) { create_developer(name: "bob") }
  let(:alice_token) { issue_token_for(alice).first }

  describe "token validation" do
    it "rejects a request without a token" do
      get "/api/v1/products"

      expect(response).to have_http_status(:unauthorized)
      expect(json_body).to eq("error" => { "code" => "unauthorized",
                                           "message" => "Authentication required" })
    end

    it "rejects a modified token" do
      tampered = alice_token.sub(/\.[^.]+\z/, ".invalidsignature")
      get "/api/v1/products", headers: auth_headers(tampered)

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects an expired JWT" do
      token, = issue_token_for(alice, token_exp: 1.minute.ago)
      get "/api/v1/products", headers: auth_headers(token)

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects a valid JWT whose database session has expired" do
      token, = issue_token_for(alice, expires_at: 1.minute.ago, token_exp: 10.minutes.from_now)
      get "/api/v1/products", headers: auth_headers(token)

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects a token with the wrong type" do
      session = alice.api_sessions.create!(jti: SecureRandom.uuid, expires_at: 10.minutes.from_now)
      token = JsonWebToken.encode({ sub: alice.id.to_s, typ: "buyer", jti: session.jti,
                                    session_id: session.id }, exp: session.expires_at)
      get "/api/v1/products", headers: auth_headers(token)

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "logout" do
    it "makes the old token unusable (401 after logout)" do
      delete "/api/v1/api_sessions/logout", headers: auth_headers(alice_token)
      expect(response).to have_http_status(:ok)

      get "/api/v1/api_developers", headers: auth_headers(alice_token)
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "full login flow" do
    it "logs in, uses the token, and never exposes password_digest" do
      post "/api/v1/api_sessions",
           params: { api_developer: { name: "alice", password: AuthHelpers::TEST_PASSWORD } },
           as: :json
      expect(response).to have_http_status(:created)

      token = json_body["token"]
      get "/api/v1/api_developers", headers: auth_headers(token)

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("password_digest")
    end

    it "returns the same error for unknown name and wrong password" do
      post "/api/v1/api_sessions", params: { api_developer: { name: "nobody", password: "x" } }, as: :json
      unknown_name = json_body

      post "/api/v1/api_sessions", params: { api_developer: { name: "alice", password: "x" } }, as: :json

      expect(json_body).to eq(unknown_name)
    end
  end

  describe "object ownership between two developers" do
    let!(:bob_session) { issue_token_for(bob).last }
    let!(:bob_product) { bob.products.create!(name: "Bolu", price: 55_000, stock: 5) }

    it "Alice cannot read or revoke Bob's session" do
      get "/api/v1/api_sessions/#{bob_session.id}", headers: auth_headers(alice_token)
      expect(response).to have_http_status(:not_found)

      delete "/api/v1/api_sessions/#{bob_session.id}", headers: auth_headers(alice_token)
      expect(response).to have_http_status(:not_found)
      expect(ApiSession.exists?(bob_session.id)).to be(true)
    end

    it "Alice cannot update or delete Bob's product" do
      patch "/api/v1/products/#{bob_product.id}",
            params: { product: { price: 1 } }, headers: auth_headers(alice_token), as: :json
      expect(response).to have_http_status(:not_found)

      delete "/api/v1/products/#{bob_product.id}", headers: auth_headers(alice_token)
      expect(response).to have_http_status(:not_found)

      expect(bob_product.reload.price).to eq(55_000)
    end

    it "Alice cannot assign a product to Bob" do
      post "/api/v1/products",
           params: { product: { name: "Fake", price: 1, stock: 1, api_developer_id: bob.id } },
           headers: auth_headers(alice_token), as: :json

      expect(response).to have_http_status(:created)
      expect(Product.find(json_body["id"]).api_developer).to eq(alice)
    end
  end
end
