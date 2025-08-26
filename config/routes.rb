# frozen_string_literal: true

require "resque/server"
Rails.application.routes.draw do
  resources :contexts do
    resources :conversations do
      resources :messages
    end
  end

  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
  mount ActionCable.server => "/cable"
  resources :events, only: %i[index show] do
    collection do
      get :types
      get :checklist
    end
  end
  get "pub/:uuid", to: "maps#public_asset"
  get "pub/:uuid/:layer/:z/:x/:y.pbf", to: "maps#public_layer"
  get "pub/:uuid/:layer/:id/weather.json", to: "maps#public_weather"
  get "pub/:uuid/:layer.json", to: "maps#public_layer_capabilities"
  get "documentation/:slug", to: "documentation#show", constraints: {slug: %r([^/]+)}, as: "documentation"
  get "documentation/", to: "documentation#index"
  resources :documentation_pages
  resources :feature_result_overrides
  default_url_options host: ENV.fetch("HOST", "example.keyros.org")
  resources :result_registerings, only: %i[show]
  resources :result_registering_logs
  resources :layer_aggregations do
    resources :feature_public_displays
  end
  resources :layer_styles do
    collection { get "gradient/:nb_colors", to: "layer_styles#gradient" }
  end
  resources :forecastable_entities
  resources :forecastable_models do
    resources :layer_feature_evaluators do
      resources :result_registerings, except: %i[edit update]
    end
    member do
      get :evaluators
      put :purge
    end
    collection do
      get :available
      get :editor
    end
    resources :forecast_bulletins do
      member do
        get :copy
        get :evaluations
      end
      collection { get :latest }
    end
  end

  authenticate :user, -> user { user.has_role?(Role::SUPERADMIN) } do
    mount Coverband::Reporters::Web.new, at: "/coverage" if Settings.track_coverage
    mount Resque::Server.new, at: "/jobs"
    mount Flipper::UI.app(Flipper) => "/flipper"
  end

  resources :feature_results do
    # Ici on indique que, en plus des routes CRUD standard, on veut ajouter une route
    # "collection" indique que ça ne concerne pas une instance en particulier
    # Ça va donc créer une route POST "feature_results/create_many"
    collection { post "create_many" }

    # "member" specifies a specific route
    # GET /feature_results/:id/analyze
    # Router will look for "#analyze" in the controller
    member { get "analyze" }
  end

  resources :forecast_bulletins do
    member do
      get :feature_results
      get :alternatives
      get "layer/:layer_id" => "forecast_bulletins#feature_results_by_layer"
      get "map/:map_id" => "forecast_bulletins#feature_results_by_map"
      get "map_day/:map_id" => "forecast_bulletins#feature_results_by_map_and_day"
      put "/forecast_bulletins/:id/feature_results.json" => "forecast_bulletins#update_feature_results"
    end
    collection do
      get "latest"
      get "dates"
      get ":forecastable_model_name/latest" => "forecast_bulletins#latest"
      get ":forecastable_model_name/latest/:count" => "forecast_bulletins#latest_many"
      post ":forecastable_model_name/results" => "forecast_bulletins#results"
    end

    resources :layer_feature_evaluators, path: "evaluators" do
      member { post :results }
    end

    resources :forecast_values do
      collection { get :current }
    end
  end

  resources :geoservers
  resources :layer_sources

  resources :feature_public_displays

  resources :layers do
    resources :feature_public_displays do
      collection { post "sort" }
    end
    collection do
      get "imported"
      get "new_import"
      get "new_third_party"
      get "icons"
      get "stakes"
      get "scenarios"
      post "scenarios", to: "layers#create_scenario"
      get "references"
    end
    member do
      get "export"
      get "group_options"
      get "filters"
      get "progress"
      get "states"
      put "states", to: "layers#update_features"
      get "relations"
      put "associations"
      get "search"
      get "features"
      get "features_filters"
      get "advanced_edit"
      get "feature_groups"
      get "features_by_ids", to: "layers#features_by_ids"
      get "icon"
    end

    resources :variables, controller: :feature_variables do
      collection { get :evaluators }

      resources :requirements
    end
    resources :feature_variables
    resources :features, only: %i[index show update] do
      resources :conversations do
        resources :messages
      end
      member do
        put "status", to: "layers#update_status"
        delete "status", to: "layers#delete_overridden_status"
        get :weather
        get :vigicrues
        get :action_plans, to: "features#plans"
        get :configuration
        get :results
        put :results, to: "features#update_results"
        put :feature_status, to: "features#update_status"
        get :threats
        get :geometry
        put :geometry, to: "features#update_geometry"
      end
      collection do
        get :search
        get :definition, to: "features#definition"
        get :result_attributes
        put :reference
      end
    end
    resources :feature_dependency_configs, path: :dependencies do
      member { get "dependency_features" }
      resources :requirements
    end
    resources :feature_threats
  end
  get "/features/search/", to: "features#search"
  get "/features/references", to: "features#references"
  post "/features/edit_bulk/", to: "features#edit_bulk"
  post "/features/update_bulk/", to: "features#update_bulk"
  post "/features/action_plans/update_bulk/", to: "features#action_plans_bulk"
  get "/adress/", to: "features#adress"
  get "/features/reference", to: "features#references"
  get "/features/:feature_class_name", to: "features#definition"

  # Module d'authentification
  devise_for :users, controllers: {sessions: "users/sessions", confirmations: "users/confirmations"}

  resources :organisations do
    member { get :layers, to: "layers#index" }
    member { post :upload, to: "organisations#upload_for_organisation" }

    member do
      get :crisis_cells
      get :settings
      patch :settings, action: :update_settings
      get :children
      get :child
      get :users_list
    end
    collection do
      post :upload
      get :crisis_cells
      get :settings
      patch :settings, action: :update_settings
      get :children
      get :child
      get :users_list
    end
    member do
      get :layers, to: "layers#index"
      post :upload, to: "organisations#upload_for_organisation"
      post :upload_for_organisation
      get :start_demo, to: "routing#start_demo"
      get :stop_demo, to: "routing#stop_demo"
      get :routes, to: "routing#routes"
    end

    collection { post :upload }
    resources :users
    resources :crisis_cells
  end

  resources :maps do
    collection do
      get "default"
      get "example"
    end
    member do
      get "organisation"
      get "legend"
      get "stations"
      get :public
      post :public, to: "maps#create_public"
      get "public/:uuid", to: "maps#show_public"
      put "public/:uuid", to: "maps#edit_public"
    end
  end
  resources :users do
    member do
      post "token", to: "users#generate_token"
      delete "token", to: "users#delete_token"
    end
    collection do
      get "tos"
      get "me"
    end
  end
  devise_scope :user do
    get "users/confirmation/password_creation", to: "users/confirmations#password_creation"
  end
  resources :action_plans do
    collection { get "action_templates", to: "action_plans#action_templates" }
    collection { get "templates", to: "action_plans#templates" }
    collection { get "by_scenario", to: "action_plans#by_scenario" }
  end
  resources :crisis_cells do
    member { get "icon" }
  end

  resources :contacts do
    collection do
      get :search
      post :batch
    end
    member { patch :touch }
  end

  resources :shelters do
    member { patch :touch }
  end
  resources :vehicles do
    member do
      patch :touch
      get :destination
    end
  end

  resources :assets do
    collection do
      get :search
      get :asset_types
      get :locations
      post :batch
    end
    member { patch :touch }
  end

  # For testing and avoid conflict with assets pipeline
  get "/api/assets.json", to: "assets#index"
  get "/api/assets/:id.json", to: "assets#show"
  post "/api/assets.json", to: "assets#create"
  patch "/api/assets/:id.json", to: "assets#update"
  delete "/api/assets/:id.json", to: "assets#destroy"

  resources :media_center, only: %i[index show create destroy] do
    collection { get :search }
    member { patch :update_path }
  end
  resources :placemark, only: %i[index show create destroy] do
    member { get "documents", to: "placemark#get_docs_by_placemark_id" }
  end

  resources :layer_types

  get "plugins/public_routes"
  get "plugins/private_routes"

  resources :feature_dependency_configs

  # Par défaut quand on va à l'adresse racine GET /
  # On est redirigé vers la méthode #default du controller "maps" i see (je suis remonté ligne 72)
  root to: "maps#default"
  # For details on the DSL available within this file, see http://guides.rubyonrails.org/routing.html
end
