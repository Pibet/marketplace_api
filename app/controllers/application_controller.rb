class ApplicationController < ActionController::API
  include ApiErrorHandling

  private

  attr_reader :current_api_developer, :current_api_session

  # AUTHENTICATION: memastikan request membawa JWT yang sah DAN session-nya
  # masih ada di database (jadi token yang sudah logout langsung ditolak).
  def authenticate_api_developer!
    header = request.headers["Authorization"].to_s
    match = header.match(/\ABearer\s+(\S+)\z/i)
    return unauthorized(reason: "missing_bearer_token") unless match

    claims = JsonWebToken.decode(match[1])
    return unauthorized(reason: "wrong_token_type") unless claims[:typ] == "developer"

    session = ApiSession.active.find_by(
      id: claims[:session_id],
      api_developer_id: claims[:sub],
      jti: claims[:jti]
    )
    return unauthorized(reason: "session_not_active") unless session

    @current_api_session = session
    @current_api_developer = session.api_developer
  rescue JsonWebToken::DecodeError
    unauthorized(reason: "invalid_or_expired_token")
  end

  def unauthorized(reason:, message: "Authentication required")
    SecurityLog.warn("unauthorized", reason: reason, path: request.path,
                                     request_id: request.request_id)
    render_error(status: 401, code: "unauthorized", message: message)
  end

  # Serializer dengan ALLOWLIST kolom: password_digest tidak akan pernah ikut keluar.
  def developer_json(developer)
    developer.as_json(only: %i[id name created_at updated_at])
  end

  def session_json(session)
    session.as_json(only: %i[id api_developer_id ip_address expires_at created_at])
           .merge("status" => session.active? ? "active" : "expired")
  end

  def product_json(product)
    product.as_json(only: %i[id api_developer_id name description stock created_at updated_at])
           .merge("price" => money(product.price))
  end

  def order_json(order)
    order.as_json(only: %i[id api_developer_id status created_at updated_at]).merge(
      "total" => money(order.total),
      "items" => order.order_items.map do |item|
        {
          "product_id" => item.product_id,
          "product_name" => item.product.name,
          "quantity" => item.quantity,
          "unit_price" => money(item.unit_price),
          "subtotal" => money(item.subtotal)
        }
      end
    )
  end

  # Uang dikirim sebagai string "85000.00" agar tidak kehilangan presisi desimal.
  def money(value)
    format("%.2f", value)
  end
end
