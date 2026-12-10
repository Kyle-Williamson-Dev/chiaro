Rails.application.routes.draw do
  devise_for :users

  resources :workshops, only: [:index, :show, :new, :create, :edit, :update] do
    member do
      post :publish
      post :cancel
      post :reserve
      post :leave
      post :complete
      post :no_show
    end
  end

  resources :workshop_spots, only: [] do
    resources :workshop_feedbacks, only: [:new, :create]
    resources :safety_reports, only: [:new, :create]
  end

  resources :casting_calls, path: "calls", only: [:index, :show, :new, :create] do
    member do
      post :close
    end
    resources :call_applications, only: [:create], path: "apply"
  end

  resources :call_applications, only: [] do
    member do
      post :accept
      post :decline
      post :withdraw
    end
  end

  resource  :profile,  only: [:edit, :update], as: :my_profile
  resources :profiles, only: [:show]           # /profiles/:id, which is anyone's
  resources :bookings, only: [:index, :show, :new, :create] do
    resources :feedbacks, only: [:new, :create]
    resources :safety_reports, only: [:new, :create]
    member do
      post :confirm
      post :complete
      post :cancel
      patch :chaperone
      post :acknowledge_chaperone
      patch :plan
      post :deliver
      patch :delivery_date
      post :rate_delivery
    end
    resource :safety_buddy, only: [:new, :create, :destroy] do
      post :check_in
    end
  end

  resources :connections, only: [:index, :create, :destroy] do
    member do
      post :accept
      post :decline
    end
  end

  resources :members, only: [:index]

  resources :portfolio_photos, only: [:show, :update, :destroy]

  resource :inbox, only: [:show]

  namespace :admin do
    resources :members, only: [:index] do
      member do
        post :approve
        post :decline
      end
    end
    resources :safety_reports, only: [:index, :show] do
      member do
        post :review
      end
    end
  end

  resource :boundaries, only: [:edit, :update]

  resources :trips, only: [:index, :new, :create, :destroy]

  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?

  get "safety/:token", to: "safety_checks#show", as: :safety_check

  root "pages#home"
end