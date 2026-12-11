require "rails_helper"

RSpec.describe "Log sanitization", type: :request do
  let!(:developer) { create_developer(name: "log_dev") }

  it "filters password, token, jti and authorization" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    filtered = filter.filter(
      "api_developer" => { "name" => "log_dev", "password" => "secret-value" },
      "token" => "eyJ.abc.def", "jti" => "uuid", "authorization" => "Bearer eyJ"
    )

    expect(filtered.dig("api_developer", "password")).to eq("[FILTERED]")
    expect(filtered.dig("api_developer", "name")).to eq("log_dev")
    expect(filtered.values_at("token", "jti", "authorization")).to all(eq("[FILTERED]"))
  end

  it "never writes the password or the issued JWT into the request log" do
    io = StringIO.new
    test_logger = ActiveSupport::Logger.new(io)
    original_rails_logger = Rails.logger
    original_controller_logger = ActionController::Base.logger

    begin
      Rails.logger = test_logger
      ActionController::Base.logger = test_logger

      post "/api/v1/api_sessions",
           params: { api_developer: { name: "log_dev", password: AuthHelpers::TEST_PASSWORD } },
           as: :json
    ensure
      Rails.logger = original_rails_logger
      ActionController::Base.logger = original_controller_logger
    end

    log = io.string
    expect(response).to have_http_status(:created)
    expect(log).to include("[FILTERED]")
    expect(log).to include("[security] event=login_success")
    expect(log).not_to include(AuthHelpers::TEST_PASSWORD)
    expect(log).not_to include(json_body["token"])
  end
end
