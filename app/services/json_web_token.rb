class JsonWebToken
  ALGORITHM = "HS256"
  ISSUER = "marketplace-api"
  AUDIENCE = "marketplace-developers"
  EXPIRATION = 30.minutes

  class DecodeError < StandardError; end

  def self.encode(payload, exp:)
    claims = payload.merge(
      iat: Time.current.to_i, exp: exp.to_i,
      iss: ISSUER, aud: AUDIENCE
    )
    JWT.encode(claims, secret_key, ALGORITHM)
  end

  def self.decode(token)
    payload, = JWT.decode(
      token, secret_key, true,
      algorithm: ALGORITHM,
      verify_expiration: true,
      verify_iss: true, iss: ISSUER,
      verify_aud: true, aud: AUDIENCE,
      required_claims: %w[sub typ jti session_id iat exp iss aud]
    )
    payload.with_indifferent_access
  rescue JWT::DecodeError
    raise DecodeError, "Invalid or expired token"
  end

  def self.secret_key
    ENV["JWT_SECRET"].presence ||
      Rails.application.credentials.jwt_secret.presence ||
      raise("JWT_SECRET is not configured")
  end
end
