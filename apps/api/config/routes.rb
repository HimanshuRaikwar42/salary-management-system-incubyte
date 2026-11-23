Rails.application.routes.draw do
  devise_for :users, skip: :all

  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      get "health", to: "health#show"
      post "login", to: "sessions#create"
      delete "logout", to: "sessions#destroy"
      get "me", to: "sessions#show"
      resources :organizations, only: [:index, :show]
      resources :employees, only: [:index, :show]
      resources :salary_structures, only: [:index, :show, :create, :update] do
        member { post :approve }
      end
      resources :payroll_runs, only: [:index, :show, :create] do
        member do
          post :recalculate
          post :submit
          post :approve
          post :lock
        end
      end
      resources :payslips, only: [:index, :show] do
        member { get :pdf }
      end
      resources :payment_batches, only: [:index, :show, :create] do
        member do
          get :export
          post :pay
        end
      end
      resources :statutory_policies, only: [:index, :show, :create, :update] do
        member { post :activate }
      end
      resources :audit_events, only: [:index]
      resources :attendance_imports, only: [:index, :show, :create]
      resources :attendance_records, only: [:index]
      post "integrations/attendance", to: "attendance_imports#create"
    end
  end
end
