module ApiAuth
  # Dipanggil HANYA setelah password terverifikasi di controller login.
  class DeveloperTokenIssuer
    def self.call(api_developer:, request:)
      expires_at = Time.current + JsonWebToken::EXPIRATION

      ApiSession.transaction do
        session = api_developer.api_sessions.create!(
          jti: SecureRandom.uuid,
          ip_address: request.remote_ip,
          expires_at: expires_at,
          metadata: { user_agent: request.user_agent }
        )

        token = JsonWebToken.encode(
          { sub: api_developer.id.to_s, typ: "developer",
            session_id: session.id, jti: session.jti },
          exp: session.expires_at
        )

        { token: token, session: session, expires_at: session.expires_at }
      end
    end
  end
end
