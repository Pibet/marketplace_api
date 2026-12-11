module Api
  module V1
    class ApiDevelopersController < ApplicationController
      before_action :authenticate_api_developer!

      # Sengaja hanya mengembalikan akun sendiri, bukan semua developer.
      def index
        render json: [developer_json(current_api_developer)]
      end

      def show
        unless params[:id].to_s == current_api_developer.id.to_s
          raise ActiveRecord::RecordNotFound.new("Developer not found", "Developer")
        end

        render json: developer_json(current_api_developer)
      end
    end
  end
end
