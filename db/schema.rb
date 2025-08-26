# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2023_09_01_190815) do
  create_schema "layers"
  create_schema "projections"

  # These are extensions that must be enabled in order to support this database
  enable_extension "pgcrypto"
  enable_extension "plpgsql"
  enable_extension "postgis"
  enable_extension "pgrouting"
  enable_extension "uuid-ossp"

  create_table "action_mailbox_inbound_emails", force: :cascade do |t|
    t.integer "status", default: 0, null: false
    t.string "message_id", null: false
    t.string "message_checksum", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["message_id", "message_checksum"], name: "index_action_mailbox_inbound_emails_uniqueness", unique: true
  end

  create_table "action_plan_effects", force: :cascade do |t|
    t.bigint "action_plan_id", null: false
    t.string "attribute_name"
    t.integer "delay"
    t.integer "effect_duration"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action_plan_id"], name: "index_action_plan_effects_on_action_plan_id"
  end

  create_table "action_plan_resources", force: :cascade do |t|
    t.string "name"
    t.integer "quantity", default: 0, null: false
    t.bigint "action_plan_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action_plan_id"], name: "index_action_plan_resources_on_action_plan_id"
  end

  create_table "action_plan_types", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "action_plans", force: :cascade do |t|
    t.bigint "action_plan_type_id", null: false
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "layer_id"
    t.index ["action_plan_type_id"], name: "index_action_plans_on_action_plan_type_id"
    t.index ["layer_id"], name: "index_action_plans_on_layer_id"
  end

  create_table "action_text_rich_texts", force: :cascade do |t|
    t.string "name", null: false
    t.text "body"
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", precision: nil, null: false
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "documentation_pages", force: :cascade do |t|
    t.string "title", limit: 255, default: "Sans titre", null: false, comment: "Page title"
    t.integer "position", default: 0, null: false, comment: "Page position in the documentation"
    t.bigint "parent_page_id", comment: "Parent page"
    t.string "roles", default: ["admin"], null: false, comment: "List of roles that can access this page", array: true
    t.string "view_path", null: false, comment: "Path to the view file"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "slug", limit: 255, default: "", null: false, comment: "Page slug"
    t.index ["parent_page_id"], name: "index_documentation_pages_on_parent_page_id"
  end

  create_table "events", force: :cascade do |t|
    t.string "type", null: false, comment: "The type of the event"
    t.string "eventable_type", null: false
    t.bigint "eventable_id", null: false, comment: "The object that the event is about"
    t.string "action", null: false, comment: "The action that the event is about"
    t.datetime "occured_at", default: -> { "CURRENT_TIMESTAMP" }, null: false, comment: "The date and time when the event occured"
    t.jsonb "details", default: {}, null: false, comment: "The details of the event"
    t.string "created_by_type"
    t.bigint "created_by_id", comment: "The user or service who created the event"
    t.bigint "forecast_bulletin_id", comment: "The forecast bulletin that the event is about"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_type", "created_by_id"], name: "index_events_on_created_by_type_and_created_by_id"
    t.index ["eventable_type", "eventable_id"], name: "index_events_on_eventable_type_and_eventable_id"
    t.index ["forecast_bulletin_id"], name: "index_events_on_forecast_bulletin_id"
    t.index ["occured_at"], name: "index_events_on_occured_at"
    t.index ["type"], name: "index_events_on_type"
  end

  create_table "feature_dependency_configs", force: :cascade do |t|
    t.bigint "layer_id", null: false
    t.bigint "dependency_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "feature_attribute"
    t.string "dependency_attribute"
    t.index ["dependency_id"], name: "index_feature_dependency_configs_on_dependency_id"
    t.index ["layer_id"], name: "index_feature_dependency_configs_on_layer_id"
  end

  create_table "feature_public_displays", force: :cascade do |t|
    t.string "layer_type", null: false
    t.bigint "layer_id", null: false
    t.string "attribute_name", null: false
    t.jsonb "column_name", null: false
    t.string "public_name", null: false
    t.integer "position", null: false
    t.jsonb "include_path", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["layer_type", "layer_id"], name: "index_feature_public_displays_on_layer_type_and_layer_id"
  end

  create_table "feature_result_overrides", force: :cascade do |t|
    t.boolean "is_functional", default: false, null: false, comment: "Is the feature functional"
    t.jsonb "details", default: {}, null: false, comment: "Details of the feature state"
    t.string "overridden_by_type", null: false
    t.bigint "overridden_by_id", null: false, comment: "Thing that overrides the feature result"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["overridden_by_type", "overridden_by_id"], name: "index_feature_result_overrides_on_overridden_by"
  end

  create_table "feature_results", force: :cascade do |t|
    t.string "feature_type", null: false
    t.bigint "feature_id", null: false
    t.boolean "is_functional", null: false
    t.datetime "value_at", precision: nil, null: false
    t.string "estimated_by_type", null: false
    t.bigint "estimated_by_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "evaluated_by_type", null: false
    t.bigint "evaluated_by_id", null: false
    t.jsonb "details", default: {}, null: false, comment: "Details of the feature result"
    t.string "evaluated_attribute"
    t.bigint "result_registering_id"
    t.bigint "feature_result_override_id"
    t.index ["estimated_by_type", "estimated_by_id", "feature_type", "evaluated_by_type", "evaluated_by_id", "id"], name: "index_feature_results_search"
    t.index ["estimated_by_type", "estimated_by_id"], name: "index_feature_results_on_estimated_by_type_and_estimated_by_id"
    t.index ["evaluated_by_type", "evaluated_by_id"], name: "index_feature_results_on_evaluated_by_type_and_evaluated_by_id"
    t.index ["feature_result_override_id"], name: "index_feature_results_on_feature_result_override_id"
    t.index ["feature_type", "feature_id"], name: "index_feature_results_on_feature_type_and_feature_id"
    t.index ["result_registering_id"], name: "index_feature_results_on_result_registering_id"
  end

  create_table "feature_variables", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "layer_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "variable_type", default: "number", null: false
    t.index ["layer_id"], name: "index_feature_variables_on_layer_id"
  end

  create_table "flipper_features", force: :cascade do |t|
    t.string "key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_flipper_features_on_key", unique: true
  end

  create_table "flipper_gates", force: :cascade do |t|
    t.string "feature_key", null: false
    t.string "key", null: false
    t.string "value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["feature_key", "key", "value"], name: "index_flipper_gates_on_feature_key_and_key_and_value", unique: true
  end

  create_table "forecast_alternatives", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "forecastable_model_id", null: false
    t.index ["forecastable_model_id"], name: "index_forecast_alternatives_on_forecastable_model_id"
  end

  create_table "forecast_bulletins", force: :cascade do |t|
    t.string "name"
    t.datetime "issued_at", precision: nil, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "forecast_alternative_id"
    t.index ["forecast_alternative_id"], name: "index_forecast_bulletins_on_forecast_alternative_id"
  end

  create_table "forecast_values", force: :cascade do |t|
    t.float "value", null: false
    t.datetime "occurs_at", precision: nil, null: false
    t.string "feature_type", null: false
    t.bigint "feature_id", null: false
    t.string "attribute_name", null: false
    t.bigint "forecast_bulletin_id", null: false
    t.integer "time_interval", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "human_readable_value", limit: 255, comment: "Human readable value for the forecast value"
    t.index ["feature_type", "feature_id"], name: "index_forecast_values_on_feature_type_and_feature_id"
    t.index ["forecast_bulletin_id"], name: "index_forecast_values_on_forecast_bulletin_id"
  end

  create_table "forecastable_model_entries", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "forecastable_model_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["forecastable_model_id"], name: "index_forecastable_model_entries_on_forecastable_model_id"
  end

  create_table "forecastable_models", force: :cascade do |t|
    t.string "name", null: false
    t.string "forecasted_type"
    t.string "attribute_name", null: false
    t.string "type", default: "ForecastableModel::UserDefined", null: false
    t.jsonb "time_intervals", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "interval_type", default: "hours", null: false
  end

  create_table "geoservers", force: :cascade do |t|
    t.string "name", null: false
    t.string "url", null: false
    t.string "workspace", null: false
    t.string "postgis_datastore"
    t.string "env_user", null: false
    t.string "env_password", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "layer_aggregations", force: :cascade do |t|
    t.string "name", null: false, comment: "Layer aggregation name"
    t.string "workspace", default: "topp", null: false, comment: "Geoserver workspace"
    t.string "title", null: false, comment: "Layer aggregation title"
    t.string "projections", default: "EPSG:4326", null: false, comment: "Layer aggregation projections"
    t.string "mode", default: "SINGLE", null: false, comment: "Layer aggregation mode"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
  end

  create_table "layer_aggregations_layers", force: :cascade do |t|
    t.bigint "layer_id", null: false
    t.bigint "layer_aggregation_id", null: false
    t.index ["layer_aggregation_id"], name: "index_layer_aggregations_layers_on_layer_aggregation_id"
    t.index ["layer_id"], name: "index_layer_aggregations_layers_on_layer_id"
  end

  create_table "layer_aggregations_maps", force: :cascade do |t|
    t.bigint "map_id", null: false
    t.bigint "layer_aggregation_id", null: false
    t.index ["layer_aggregation_id"], name: "index_layer_aggregations_maps_on_layer_aggregation_id"
    t.index ["map_id"], name: "index_layer_aggregations_maps_on_map_id"
  end

  create_table "layer_feature_evaluators", force: :cascade do |t|
    t.string "type", null: false
    t.bigint "feature_variable_id"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "config"
    t.bigint "forecastable_model_id"
    t.index ["feature_variable_id"], name: "index_layer_feature_evaluators_on_feature_variable_id"
    t.index ["forecastable_model_id"], name: "index_layer_feature_evaluators_on_forecastable_model_id"
  end

  create_table "layer_sources", force: :cascade do |t|
    t.string "name"
    t.json "fields"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "is_import_default", default: false
  end

  create_table "layer_style_rules", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "layer_style_id", null: false
    t.jsonb "style", default: {}
    t.jsonb "filters", default: []
    t.jsonb "symbolizer_args", default: []
    t.jsonb "time_field", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["layer_style_id"], name: "index_layer_style_rules_on_layer_style_id"
  end

  create_table "layer_styles", force: :cascade do |t|
    t.jsonb "used_attributes"
    t.bigint "layer_id", null: false
    t.jsonb "rules"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "icons", default: {}
    t.index ["layer_id"], name: "index_layer_styles_on_layer_id"
  end

  create_table "layer_types", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "is_default", default: false
  end

  create_table "layers", force: :cascade do |t|
    t.string "name"
    t.string "source_url"
    t.string "projection"
    t.string "locale", default: "LATIN1"
    t.string "format", default: "image/png8"
    t.string "version", default: "1.1.1"
    t.boolean "tiled", default: true
    t.integer "z_index", default: 1
    t.boolean "is_visible_by_default", default: true
    t.text "layers"
    t.text "attributions"
    t.float "opacity_by_default", default: 1.0
    t.bigint "layer_source_id"
    t.bigint "layer_type_id"
    t.boolean "is_imported", default: false
    t.string "filename"
    t.string "schema"
    t.text "sql_view"
    t.string "workspace"
    t.string "sql_table"
    t.string "feature_type"
    t.string "feature_class_name"
    t.boolean "is_resource", default: false, null: false
    t.bigint "original_layer_id", comment: "Original layer"
    t.text "geoserver_query", comment: "Geoserver query"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.jsonb "group_options"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "feature_identifier_attribute", comment: "The name of the attribute that uniquely identifies a feature"
    t.index ["layer_source_id"], name: "index_layers_on_layer_source_id"
    t.index ["layer_type_id"], name: "index_layers_on_layer_type_id"
    t.index ["original_layer_id"], name: "index_layers_on_original_layer_id"
  end

  create_table "layers_maps", force: :cascade do |t|
    t.bigint "layer_id"
    t.bigint "map_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["layer_id"], name: "index_layers_maps_on_layer_id"
    t.index ["map_id"], name: "index_layers_maps_on_map_id"
  end

  create_table "maps", force: :cascade do |t|
    t.string "name", null: false
    t.float "longitude", default: 2.34, null: false
    t.float "latitude", default: 48.85, null: false
    t.integer "default_zoom", default: 15
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "plugins", force: :cascade do |t|
    t.string "name"
    t.string "version"
    t.string "url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "requirements", force: :cascade do |t|
    t.bigint "feature_dependency_config_id", null: false
    t.string "feature_attribute", null: false
    t.string "feature_result", null: false
    t.string "comparator", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "dependency_variable_id"
    t.string "compared_value"
    t.string "dependency_type"
    t.bigint "dependency_id"
    t.index ["dependency_type", "dependency_id"], name: "index_requirements_on_dependency_type_and_dependency_id"
    t.index ["dependency_variable_id"], name: "index_requirements_on_dependency_variable_id"
    t.index ["feature_dependency_config_id"], name: "index_requirements_on_feature_dependency_config_id"
  end

  create_table "result_registering_logs", force: :cascade do |t|
    t.bigint "result_registering_id", null: false
    t.string "feature_type"
    t.bigint "feature_id"
    t.string "level"
    t.string "message"
    t.jsonb "details"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["feature_type", "feature_id"], name: "index_result_registering_logs_on_feature_type_and_feature_id"
    t.index ["result_registering_id"], name: "index_result_registering_logs_on_result_registering_id"
  end

  create_table "result_registerings", force: :cascade do |t|
    t.bigint "forecast_bulletin_id", null: false
    t.bigint "layer_feature_evaluator_id", null: false
    t.datetime "started_at", precision: nil
    t.datetime "completed_at", precision: nil
    t.string "status", default: "pending"
    t.integer "elapsed_time"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["forecast_bulletin_id"], name: "index_result_registerings_on_forecast_bulletin_id"
    t.index ["layer_feature_evaluator_id"], name: "index_result_registerings_on_layer_feature_evaluator_id"
  end

  create_table "roles", force: :cascade do |t|
    t.string "name"
    t.string "resource_type"
    t.bigint "resource_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["name", "resource_type", "resource_id"], name: "index_roles_on_name_and_resource_type_and_resource_id"
    t.index ["resource_type", "resource_id"], name: "index_roles_on_resource_type_and_resource_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: ""
    t.string "encrypted_password", default: ""
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at", precision: nil
    t.datetime "remember_created_at", precision: nil
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at", precision: nil
    t.datetime "last_sign_in_at", precision: nil
    t.inet "current_sign_in_ip"
    t.inet "last_sign_in_ip"
    t.string "confirmation_token"
    t.datetime "confirmed_at", precision: nil
    t.datetime "confirmation_sent_at", precision: nil
    t.string "unconfirmed_email"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "first_name"
    t.string "last_name"
    t.string "username"
    t.boolean "is_ad", default: false, null: false
    t.string "unique_session_id"
    t.string "api_token"
    t.boolean "api_only", default: false, null: false, comment: "If true, the user can only access the API"
    t.bigint "map_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["map_id"], name: "index_users_on_map_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  create_table "users_roles", id: false, force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "role_id"
    t.index ["role_id"], name: "index_users_roles_on_role_id"
    t.index ["user_id", "role_id"], name: "index_users_roles_on_user_id_and_role_id"
    t.index ["user_id"], name: "index_users_roles_on_user_id"
  end

  create_table "value_modificators", force: :cascade do |t|
    t.bigint "action_plan_effect_id", null: false
    t.string "modificator_type"
    t.integer "add_value"
    t.string "replace_by_value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action_plan_effect_id"], name: "index_value_modificators_on_action_plan_effect_id"
  end

  add_foreign_key "action_plan_effects", "action_plans"
  add_foreign_key "action_plans", "action_plan_types"
  add_foreign_key "action_plans", "layers"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "documentation_pages", "documentation_pages", column: "parent_page_id"
  add_foreign_key "events", "forecast_bulletins"
  add_foreign_key "feature_dependency_configs", "layers"
  add_foreign_key "feature_dependency_configs", "layers", column: "dependency_id"
  add_foreign_key "feature_results", "feature_result_overrides"
  add_foreign_key "feature_results", "result_registerings"
  add_foreign_key "feature_variables", "layers"
  add_foreign_key "forecast_alternatives", "forecastable_models"
  add_foreign_key "forecast_bulletins", "forecast_alternatives"
  add_foreign_key "forecast_values", "forecast_bulletins"
  add_foreign_key "forecastable_model_entries", "forecastable_models"
  add_foreign_key "layer_aggregations_layers", "layer_aggregations"
  add_foreign_key "layer_aggregations_layers", "layers"
  add_foreign_key "layer_aggregations_maps", "layer_aggregations"
  add_foreign_key "layer_aggregations_maps", "maps"
  add_foreign_key "layer_feature_evaluators", "feature_variables"
  add_foreign_key "layer_feature_evaluators", "forecastable_models"
  add_foreign_key "layer_style_rules", "layer_styles"
  add_foreign_key "layer_styles", "layers"
  add_foreign_key "layers", "layers", column: "original_layer_id"
  add_foreign_key "requirements", "feature_dependency_configs"
  add_foreign_key "requirements", "feature_variables", column: "dependency_variable_id"
  add_foreign_key "result_registering_logs", "result_registerings"
  add_foreign_key "result_registerings", "forecast_bulletins"
  add_foreign_key "result_registerings", "layer_feature_evaluators"
  add_foreign_key "users", "maps"
  add_foreign_key "value_modificators", "action_plan_effects"
end
