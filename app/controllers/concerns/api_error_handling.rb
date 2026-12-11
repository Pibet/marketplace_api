# ERROR CONTRACT
# Semua error API memakai bentuk yang SAMA:
#
#   {
#     "error": {
#       "code": "validation_failed",        # kode tetap, mudah dicek program
#       "message": "Validation failed",     # kalimat untuk manusia
#       "details": { "price": ["must be greater than or equal to 0"] }  # opsional
#     }
#   }
#
# Daftar kode lengkap ada di docs/ERROR_CONTRACT.md.
module ApiErrorHandling
  extend ActiveSupport::Concern

  class ApiError < StandardError
    attr_reader :status, :code, :details

    def initialize(status:, code:, message:, details: nil)
      @status = status
      @code = code
      @details = details
      super(message)
    end
  end

  included do
    # rescue_from dicek dari BAWAH ke ATAS, jadi penangkap umum ditaruh paling atas.
    rescue_from StandardError, with: :render_internal_error

    rescue_from ApiError do |e|
      render_error(status: e.status, code: e.code, message: e.message, details: e.details)
    end

    rescue_from ActiveRecord::RecordNotFound do |e|
      render_error(status: 404, code: "not_found",
                   message: "#{e.model.presence || 'Resource'} not found")
    end

    rescue_from ActiveRecord::RecordInvalid do |e|
      render_error(status: 422, code: "validation_failed", message: "Validation failed",
                   details: e.record.errors.to_hash)
    end

    rescue_from ActiveRecord::RecordNotUnique do
      render_error(status: 409, code: "conflict", message: "Resource already exists")
    end

    rescue_from ActiveRecord::InvalidForeignKey do
      render_error(status: 409, code: "conflict", message: "Resource is still referenced")
    end

    rescue_from ActiveRecord::CheckViolation do
      render_error(status: 422, code: "constraint_violation",
                   message: "Data violates a database constraint")
    end

    rescue_from ActionController::ParameterMissing do |e|
      render_error(status: 400, code: "bad_request", message: "Missing or invalid parameter",
                   details: { param: e.param.to_s })
    end

    rescue_from ActionDispatch::Http::Parameters::ParseError do
      render_error(status: 400, code: "invalid_json", message: "Request body is not valid JSON")
    end

    rescue_from Orders::PlaceOrder::InvalidItems do |e|
      render_error(status: 422, code: "invalid_items", message: e.message)
    end

    rescue_from Orders::PlaceOrder::InsufficientStock do |e|
      render_error(status: 422, code: "insufficient_stock", message: e.message,
                   details: { product_id: e.product_id, requested: e.requested,
                              available: e.available })
    end

    rescue_from Orders::CancelOrder::InvalidState do |e|
      render_error(status: 409, code: "invalid_state", message: e.message)
    end
  end

  private

  def render_error(status:, code:, message:, details: nil)
    body = { error: { code: code, message: message } }
    body[:error][:details] = details if details.present?
    render json: body, status: status
  end

  def render_internal_error(exception)
    # Di development/test error asli tetap dimunculkan supaya mudah di-debug.
    raise exception unless Rails.env.production?

    # Hanya kelas error + request_id yang dicatat; tidak ada params/token.
    SecurityLog.warn("internal_error", error_class: exception.class.name,
                                       request_id: request.request_id)
    render_error(status: 500, code: "internal_error", message: "Something went wrong")
  end
end
