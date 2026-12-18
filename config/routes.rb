Rails.application.routes.draw do

  get "up" => "rails/health#show", as: :rails_health_check
  root "home#index"

  resources :products
  resources :vendors
  resources :customers

  resources :purchase_invoices do
    post :finalize, on: :member
  end

  resources :payments, only: %i[index new create show]

  resources :inventory, only: [:index] do
    collection do
      get :new_adjustment
      post :create_adjustment
    end

    member do
      get :movements
    end
  end

  resources :purchase_returns, only: %i[index new create show] do
    member do
      patch :finalize
    end
  end

  get "dashboard", to: "dashboard#index", as: :dashboard

  resources :sales_invoices do
    post :finalize, on: :member
  end

  namespace :reports do
    get "sales", to: "sales#index", as: :sales
    get "purchases", to: "purchases#index", as: :purchases
    get "inventory", to: "inventory#index", as: :inventory
    get "payments", to: "payments#index", as: :payments
    get "gst", to: "gst#index", as: :gst
    get "expenses", to: "expenses#index", as: :expenses
  end

  resources :expenses
  resources :expense_categories


end
