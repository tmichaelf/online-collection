Rails.application.routes.draw do
  root "home#show"

  resource :session, only: %i[ new create destroy ]
  resources :passwords, param: :token, only: %i[ new create edit update ]
  resource :registration, only: %i[ new create ]

  resources :titles, only: :index do
    resource :collection_item, only: %i[ create update destroy ], module: :titles
  end
  # A title's page lives at /titles/2/caesar-iii. The slug is only for people reading the link:
  # titles are found by id, and TitlesController#show redirects any other slug to this one.
  get "titles/:id(/:slug)", to: "titles#show", as: :title
  resolve("Title") { |title, options| route_for(:title, title, slug: title.slug, **options) }
  # The collectors directory (index) is hidden for now; add :index back to restore it.
  resources :collectors, only: :show, param: :username

  namespace :admin do
    root "dashboard#show"

    resources :titles, except: :show do
      resources :faces, only: :destroy, module: :titles, param: :face
      resource :metadata_refresh, only: %i[ new create ], module: :titles
    end
    resources :users, only: %i[ index edit update destroy ]
    resources :game_lookups, only: %i[ index show ]
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
