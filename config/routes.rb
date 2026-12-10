Rails.application.routes.draw do
  # Production: send GET requests on any other host (old herokuapp.com URL, bare domain) to the canonical one
  # (config.x.canonical_host). Webhooks are left alone: a redirect would drop their POST body.
  canonical_host = Rails.configuration.x.canonical_host.presence # unset outside production
  if canonical_host
    constraints(->(req) { req.host != canonical_host && !req.path.start_with?("/whatsapp/") }) do
      get "/", to: redirect { |_params, req| "https://#{canonical_host}#{req.fullpath}" }
      get "*path", to: redirect { |_params, req| "https://#{canonical_host}#{req.fullpath}" }, format: false
    end
  end

  devise_for :users
  root to: "pages#home"
  get "challenge", to: "pages#challenge", as: :todays_challenge
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
  get "memories", to: "challenges#index", as: :memories
  resources :challenges, only: [:show, :create, :update] do
    collection { post :bonus } # unlimited extra challenge with a friend (home carousel)
    member { patch :discover } # remembers what was revealed (name on home, card scratched)
  end
  resources :contacts, only: [:index, :new, :create, :edit, :update] do
    collection { get :whatsapp }
    member { patch :favourite }
  end
  resource :profile, only: [:show, :edit, :update]
  get "friends", to: "pages#friends", as: :friends
  post "friends/:id", to: "pages#add_friend", as: :add_friend
  patch "friends/:id/accept", to: "pages#accept_friend", as: :accept_friend
  delete "friends/:id/decline", to: "pages#decline_friend", as: :decline_friend
  delete "friends/:id", to: "pages#remove_friend", as: :remove_friend

  # Badge gallery for checking styles (development only)
  get "badges", to: "badges#index" if Rails.env.development?

  # Whapi posts to the URL set in its dashboard: either with or without /messages works
  post "/whatsapp/webhook/messages", to: "whatsapp_webhooks#create"
  post "/whatsapp/webhook", to: "whatsapp_webhooks#create"
  # Opening the URL in a browser (or Whapi checking it) answers "OK" instead of a routing error
  get "/whatsapp/webhook/messages", to: "whatsapp_webhooks#show"
  get "/whatsapp/webhook", to: "whatsapp_webhooks#show"

  resources :chats, only: [:index, :show, :create] do
    resources :messages, only: [:create]
  end

  # For showing befriended users
  resources :users, only: [:show]


  # Push notifications

  # Serve app/views/pwa/* (manifest + service worker)
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  resources :push_subscriptions, only: :create
  delete "push_subscriptions", to: "push_subscriptions#destroy" # turn reminders off (by endpoint)
end
