Rails.application.routes.draw do
  # Swagger UI hanya dibuka di development/test, atau jika ENABLE_API_DOCS=1.
  if !Rails.env.production? || ENV["ENABLE_API_DOCS"] == "1"
    mount Rswag::Ui::Engine => "/api-docs"
    mount Rswag::Api::Engine => "/api-docs"
  end

  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resources :api_developers, only: %i[index show]
      resources :api_sessions, only: %i[index show create destroy] do
        delete :logout, on: :collection
      end

      resources :products
      resources :orders, only: %i[index show create] do
        patch :cancel, on: :member
      end
    end
  end
end
