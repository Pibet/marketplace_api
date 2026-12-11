require "swagger_helper"

RSpec.describe "Authentication & Sessions", type: :request do
  let(:password) { AuthHelpers::TEST_PASSWORD }
  let!(:developer) { create_developer(name: "spec_developer", password: password) }
  let!(:other_developer) { create_developer(name: "other_developer") }

  let(:token_and_session) { issue_token_for(developer) }
  let(:token) { token_and_session.first }
  let(:current_session) { token_and_session.last }
  let(:Authorization) { "Bearer #{token}" }

  path "/api/v1/api_sessions" do
    post "Developer login" do
      tags "Authentication"
      description "Satu-satunya endpoint publik. Mengembalikan JWT (berlaku 30 menit)."
      security []
      consumes "application/json"
      produces "application/json"
      parameter name: :credentials, in: :body, required: true, schema: {
        type: :object,
        properties: {
          api_developer: {
            type: :object,
            properties: {
              name: { type: :string, example: "marketplace_frontend" },
              password: { type: :string, format: :password }
            },
            required: %w[name password]
          }
        },
        required: %w[api_developer]
      }

      response "201", "Login successful" do
        let(:credentials) { { api_developer: { name: developer.name, password: password } } }

        schema type: :object,
               properties: {
                 token: { type: :string },
                 token_type: { type: :string, example: "Bearer" },
                 expires_at: { type: :string, format: "date-time" },
                 developer: { "$ref" => "#/components/schemas/Developer" },
                 session: { "$ref" => "#/components/schemas/Session" }
               },
               required: %w[token token_type expires_at developer session]

        run_test! do
          expect(json_body["token"]).to be_present
          expect(json_body["developer"]).not_to have_key("password_digest")
          expect(ApiSession.where(api_developer: developer).count).to eq(1)
        end
      end

      response "401", "Invalid credentials" do
        let(:credentials) { { api_developer: { name: developer.name, password: "wrong" } } }

        schema "$ref" => "#/components/schemas/Error"
        run_test! do
          expect(json_body.dig("error", "code")).to eq("unauthorized")
          expect(ApiSession.count).to eq(0)
        end
      end

      response "400", "Missing api_developer parameter" do
        let(:credentials) { { name: developer.name } }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(json_body.dig("error", "code")).to eq("bad_request") }
      end
    end

    get "List my sessions" do
      tags "Sessions"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Sessions of the current developer only" do
        schema type: :array, items: { "$ref" => "#/components/schemas/Session" }

        before { issue_token_for(other_developer) }

        run_test! do
          expect(json_body.map { |s| s["api_developer_id"] }.uniq).to eq([developer.id])
        end
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid" }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end
  end

  path "/api/v1/api_sessions/{id}" do
    parameter name: :id, in: :path, type: :integer

    get "Show one of my sessions" do
      tags "Sessions"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Session found" do
        let(:id) { current_session.id }

        schema "$ref" => "#/components/schemas/Session"
        run_test! { expect(json_body["status"]).to eq("active") }
      end

      response "404", "Session belongs to another developer" do
        let(:id) { issue_token_for(other_developer).last.id }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(json_body.dig("error", "code")).to eq("not_found") }
      end

      response "401", "Unauthorized" do
        let(:id) { current_session.id }
        let(:Authorization) { "Bearer invalid" }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end

    delete "Revoke one of my sessions" do
      tags "Sessions"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Session revoked" do
        let(:other_session_of_mine) { issue_token_for(developer).last }
        let(:id) { other_session_of_mine.id }

        run_test! { expect(ApiSession.exists?(other_session_of_mine.id)).to be(false) }
      end

      response "404", "Cannot revoke another developer's session" do
        let(:foreign_session) { issue_token_for(other_developer).last }
        let(:id) { foreign_session.id }

        schema "$ref" => "#/components/schemas/Error"
        run_test! { expect(ApiSession.exists?(foreign_session.id)).to be(true) }
      end
    end
  end

  path "/api/v1/api_sessions/logout" do
    delete "Logout (revoke current session)" do
      tags "Authentication"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Logged out" do
        run_test! do
          expect(ApiSession.exists?(current_session.id)).to be(false)
        end
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid" }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end
  end
end
