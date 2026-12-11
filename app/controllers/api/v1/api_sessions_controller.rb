module Api
  module V1
    class ApiSessionsController < ApplicationController
      before_action :authenticate_api_developer!, except: :create
      before_action :set_session, only: %i[show destroy]

      # Batasi percobaan login: maksimal 10 kali per 3 menit per IP.
      rate_limit to: 10, within: 3.minutes, only: :create, with: lambda {
        SecurityLog.warn("login_rate_limited", request_id: request.request_id)
        render_error(status: 429, code: "rate_limited",
                     message: "Too many login attempts. Try again later.")
      }

      # POST /api/v1/api_sessions  (login, satu-satunya endpoint publik)
      def create
        credentials = params.expect(api_developer: %i[name password])
        developer = ApiDeveloper.find_by(name: credentials[:name].to_s.strip)
        return login_failed unless developer

        result = developer.with_lock do
          if developer.authenticate(credentials[:password].to_s)
            ApiAuth::DeveloperTokenIssuer.call(api_developer: developer, request: request)
          end
        end
        return login_failed unless result

        SecurityLog.info("login_success", developer_id: developer.id,
                                          session_id: result[:session].id,
                                          request_id: request.request_id)

        render json: {
          token: result[:token],
          token_type: "Bearer",
          expires_at: result[:expires_at],
          developer: developer_json(developer),
          session: session_json(result[:session])
        }, status: :created
      end

      # GET /api/v1/api_sessions  (hanya session milik sendiri)
      def index
        sessions = current_api_developer.api_sessions.recent
        render json: sessions.map { |s| session_json(s) }
      end

      def show
        render json: session_json(@session)
      end

      # DELETE /api/v1/api_sessions/:id  (cabut session tertentu milik sendiri)
      def destroy
        @session.destroy!
        render json: { message: "Session revoked" }
      end

      # DELETE /api/v1/api_sessions/logout  (cabut session yang sedang dipakai)
      def logout
        current_api_session.destroy!
        SecurityLog.info("logout", developer_id: current_api_developer.id,
                                   request_id: request.request_id)
        render json: { message: "Logged out" }
      end

      private

      # OWNERSHIP: pencarian selalu dibatasi ke session milik developer yang login.
      # Session milik developer lain => 404 (seolah-olah tidak ada).
      def set_session
        @session = current_api_developer.api_sessions.find(params[:id])
      end

      # Pesan sama untuk "nama salah" dan "password salah" agar penyerang
      # tidak bisa menebak nama developer yang valid.
      def login_failed
        unauthorized(reason: "invalid_credentials", message: "Invalid name or password")
      end
    end
  end
end
