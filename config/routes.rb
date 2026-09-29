Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  root "dashboard#index"
  get "sign-in", to: "sessions#new", as: :sign_in
  get "auth/microsoft/callback", to: "sessions#create"
  get "auth/failure", to: "sessions#failure"
  delete "sign-out", to: "sessions#destroy", as: :sign_out
  post "demo/:role", to: "sessions#demo", as: :demo_session if Rails.env.development?
  resources :organizations, only: [ :new, :create ] do
    post :switch, on: :member
  end
  resources :equipment, except: [ :show, :destroy ] do
    patch :archive, on: :member
  end
  resources :equipment_requests, path: "requests", only: [ :index, :new, :create, :show ] do
    patch :review, on: :member
    patch :cancel, on: :member
  end
  get "timetable", to: "timetable#index"
  resources :invitations, only: [ :index, :create, :destroy ]
  get "join/:token", to: "invitations#show", as: :join
  post "join/:token", to: "invitations#accept"
end
