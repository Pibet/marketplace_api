module AuthHelpers
  TEST_PASSWORD = "LabPassword123456!" # hanya untuk test lokal

  def create_developer(name: "dev_#{SecureRandom.hex(4)}", password: TEST_PASSWORD)
    ApiDeveloper.create!(name: name, password: password)
  end

  # Membuat session di DB + JWT yang cocok. Mengembalikan [token, session].
  def issue_token_for(developer, expires_at: 30.minutes.from_now, token_exp: nil)
    session = developer.api_sessions.create!(jti: SecureRandom.uuid, expires_at: expires_at)
    token = JsonWebToken.encode(
      { sub: developer.id.to_s, typ: "developer", jti: session.jti, session_id: session.id },
      exp: token_exp || expires_at
    )
    [token, session]
  end

  def auth_headers(token)
    { "Authorization" => "Bearer #{token}", "Accept" => "application/json" }
  end

  def json_body
    JSON.parse(response.body)
  end
end
