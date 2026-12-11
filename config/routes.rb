Rails.application.routes.draw do
  root "home#show"

  # Accounts are Devise: /users/sign_in, /users/sign_up, /users/password/new and the account
  # settings page at /users/edit. Sign in with Steam goes through /users/auth/steam and back
  # to /users/auth/steam/callback. The controllers add rate limits and where to go next.
  devise_for :users, controllers: {
    sessions: "users/sessions", registrations: "users/registrations", passwords: "users/passwords",
    omniauth_callbacks: "users/omniauth_callbacks"
  }

  resources :titles, only: :index do
    resource :collection_item, only: %i[ create update destroy ], module: :titles
    resource :want, only: %i[ create destroy ], module: :titles
  end
  # A title's page lives at /titles/2/caesar-iii. The slug is only for people reading the link:
  # titles are found by id, and TitlesController#show redirects any other slug to this one.
  # The title index's search box asks /title_searches for the titles to suggest as you type.
  resources :title_searches, only: :index
  # The spine wall at /titles/spines: every title's left side photo, shrunk and stood side by side.
  namespace :titles do
    resources :spines, only: :index
  end
  get "titles/:id(/:slug)", to: "titles#show", as: :title
  resolve("Title") { |title, options| route_for(:title, title, slug: title.slug, **options) }
  # The signed-in collector's own collection as CSV files to download: /exports/titles.csv for their
  # big box games, and computers, magazines and wantlist the same way.
  # The kinds match CollectionExport::KINDS.
  resources :exports, only: :show, constraints: { id: /titles|computers|magazines|wantlist/, format: "csv" }
  # The collectors directory (index) is hidden for now; add :index back to restore it.
  # Each collector's wantlist is public like their collection: /collectors/:username/wantlist.
  # So are the computers they own: /collectors/:username/computers and /collectors/:username/computers/3,
  # which only that collector (or a superadmin) can add to, change or remove.
  resources :collectors, only: :show, param: :username do
    resource :wantlist, only: :show, module: :collectors
    resource :magazines, only: :show, module: :collectors
    resources :computers, module: :collectors
  end

  # History Time, the magazine wing: /history-time lists the publications, /history-time/ancient-warfare
  # one publication's issues and /history-time/ancient-warfare/xvii-6 a single issue. A collector
  # marks an issue as owned at /history-time/ancient-warfare/xvii-6/copy, and their magazine tracker
  # is public at /collectors/:username/magazines.
  scope "history-time", module: :history_time, as: :history_time do
    resources :publications, path: "", only: %i[ index show ], param: :slug do
      resources :issues, path: "", only: :show, param: :slug do
        resource :copy, only: %i[ create destroy ], module: :issues
      end
    end
  end

  # The admin area is ActiveAdmin: app/admin registers the dashboard, titles, users and
  # the metadata refresh and Find on Steam pages (GET /admin/titles/:title_id/metadata_refresh and /steam_link).
  ActiveAdmin.routes(self)

  namespace :admin do
    resources :titles, only: [] do
      resources :faces, only: :destroy, module: :titles, param: :face
      post :metadata_refresh, to: "metadata_refresh#create"
      post :steam_link, to: "steam_link#create"
      post :pricecharting_link, to: "pricecharting_link#create"
      resource :pricecharting_search, only: :show, module: :titles
      resource :pricecharting_preview, only: :show, module: :titles
      resource :price_refresh, only: :create, module: :titles
    end
    resources :game_lookups, only: %i[ index show ]
    resources :title_searches, only: :index
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
