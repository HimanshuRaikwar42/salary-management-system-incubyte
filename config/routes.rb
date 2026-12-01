Rails.application.routes.draw do
  devise_for :users, skip: :all

  root "frontend#show"
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      get "health", to: "health#show"
      post "login", to: "sessions#create"
      delete "logout", to: "sessions#destroy"
      get "me", to: "sessions#show"
      resources :organizations, only: [ :index, :show, :create, :update, :destroy ]
      resources :users, only: [ :index, :create, :update, :destroy ]
      resources :employees, only: [ :index, :show, :create, :update, :destroy ] do
        member { post :verify_payroll_profile }
      end
      resources :salary_structures, only: [ :index, :show, :create, :update ] do
        member { post :approve }
      end
      resources :payroll_runs, only: [ :index, :show, :create ] do
        member do
          post :recalculate
          post :submit
          post :approve
          post :lock
        end
      end
      resources :payslips, only: [ :index, :show ] do
        member { get :pdf }
      end
      resources :payment_batches, only: [ :index, :show, :create ] do
        member do
          get :export
          post :refresh_bank_details
          post :pay
        end
      end
      resources :statutory_policies, only: [ :index, :show, :create, :update, :destroy ] do
        member do
          post :activate
          post :deactivate
        end
      end
      resources :audit_events, only: [ :index ]
      resources :background_operations, only: [ :show ]
      resources :attendance_imports, only: [ :index, :show, :create ]
      resources :attendance_records, only: [ :index, :create ] do
        member do
          post :approve
          post :reject
        end
      end
      post "integrations/attendance", to: "attendance_imports#create"
    end
  end

  get "*path",
    to: "frontend#show",
    constraints: ->(request) { request.format.html? && !request.path.start_with?("/api/", "/ui/") }
end
