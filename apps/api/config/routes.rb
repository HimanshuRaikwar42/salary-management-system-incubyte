Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      get "health", to: "health#show"
      resources :organizations, only: [:index, :show]
      resources :employees, only: [:index, :show]
      resources :payroll_runs, only: [:index, :show, :create] do
        member do
          post :submit
          post :approve
          post :lock
        end
      end
    end
  end
end
