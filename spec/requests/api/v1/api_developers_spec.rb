require "swagger_helper"

RSpec.describe "API Developers", type: :request do
  let!(:developer) { create_developer(name: "spec_dev") }
  let!(:other_developer) { create_developer(name: "other_dev") }
  let(:token) { issue_token_for(developer).first }
  let(:Authorization) { "Bearer #{token}" }

  path "/api/v1/api_developers" do
    get "Current developer account" do
      tags "API Developers"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Only the current developer is returned" do
        schema type: :array, items: { "$ref" => "#/components/schemas/Developer" }

        run_test! do
          expect(json_body.map { |d| d["id"] }).to eq([developer.id])
          expect(json_body.first.keys).not_to include("password_digest")
        end
      end

      response "401", "Unauthorized" do
        let(:Authorization) { "Bearer invalid" }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end
  end

  path "/api/v1/api_developers/{id}" do
    parameter name: :id, in: :path, type: :integer

    get "Show developer account" do
      tags "API Developers"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "Own account" do
        let(:id) { developer.id }

        schema "$ref" => "#/components/schemas/Developer"
        run_test!
      end

      response "404", "Another developer's account is hidden" do
        let(:id) { other_developer.id }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end

      response "401", "Unauthorized" do
        let(:id) { developer.id }
        let(:Authorization) { "Bearer invalid" }

        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end
  end
end
