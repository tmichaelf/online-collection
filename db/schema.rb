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

ActiveRecord::Schema[8.1].define(version: 2026_12_17_015927) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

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
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "collection_items", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "title_id", null: false
    t.string "condition", default: "complete", null: false
    t.date "acquired_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["title_id"], name: "index_collection_items_on_title_id"
    t.index ["user_id", "title_id"], name: "index_collection_items_on_user_id_and_title_id", unique: true
    t.index ["user_id"], name: "index_collection_items_on_user_id"
  end

  create_table "computers", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "manufacturer"
    t.integer "release_year"
    t.string "form_factor", default: "desktop", null: false
    t.string "status", default: "working", null: false
    t.string "serial_number"
    t.date "acquired_on"
    t.string "cpu"
    t.string "motherboard"
    t.string "memory"
    t.string "graphics"
    t.string "sound"
    t.text "storage"
    t.text "drives"
    t.text "expansion_cards"
    t.string "network"
    t.text "ports"
    t.string "operating_system"
    t.string "display"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_computers_on_user_id"
  end

  create_table "history_time_copies", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "issue_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["issue_id"], name: "index_history_time_copies_on_issue_id"
    t.index ["user_id", "issue_id"], name: "index_history_time_copies_on_user_id_and_issue_id", unique: true
  end

  create_table "history_time_issues", force: :cascade do |t|
    t.bigint "publication_id", null: false
    t.string "name", null: false
    t.string "number", null: false
    t.integer "volume"
    t.integer "issue_number", null: false
    t.string "slug", null: false
    t.string "theme"
    t.text "summary"
    t.string "theme_articles", default: [], null: false, array: true
    t.string "feature_articles", default: [], null: false, array: true
    t.boolean "upcoming", default: false, null: false
    t.datetime "listed_at"
    t.bigint "shop_product_id", null: false
    t.string "shop_url"
    t.string "cover_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["publication_id", "slug"], name: "index_history_time_issues_on_publication_id_and_slug", unique: true
    t.index ["publication_id"], name: "index_history_time_issues_on_publication_id"
    t.index ["shop_product_id"], name: "index_history_time_issues_on_shop_product_id", unique: true
  end

  create_table "history_time_publications", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.string "publisher", null: false
    t.string "shop_product_type", null: false
    t.string "shop_url"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["shop_product_type"], name: "index_history_time_publications_on_shop_product_type", unique: true
    t.index ["slug"], name: "index_history_time_publications_on_slug", unique: true
  end

  create_table "settings", force: :cascade do |t|
    t.string "title_visibility", default: "every_title", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "title_prices", force: :cascade do |t|
    t.bigint "title_id", null: false
    t.string "source", null: false
    t.string "condition", null: false
    t.integer "amount_cents", null: false
    t.string "currency", default: "USD", null: false
    t.string "url"
    t.integer "sample_size"
    t.datetime "checked_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["title_id", "source", "condition"], name: "index_title_prices_on_title_id_and_source_and_condition", unique: true
    t.index ["title_id"], name: "index_title_prices_on_title_id"
  end

  create_table "titles", force: :cascade do |t|
    t.string "name", null: false
    t.string "publisher"
    t.string "developer"
    t.integer "release_year"
    t.string "genre"
    t.string "platform"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "box_width_mm"
    t.integer "box_height_mm"
    t.integer "box_depth_mm"
    t.virtual "searchable", type: :tsvector, as: "(((setweight(to_tsvector('simple'::regconfig, (COALESCE(name, ''::character varying))::text), 'A'::\"char\") || setweight(to_tsvector('simple'::regconfig, (((COALESCE(publisher, ''::character varying))::text || ' '::text) || (COALESCE(developer, ''::character varying))::text)), 'B'::\"char\")) || setweight(to_tsvector('simple'::regconfig, (((COALESCE(genre, ''::character varying))::text || ' '::text) || (COALESCE(platform, ''::character varying))::text)), 'C'::\"char\")) || setweight(to_tsvector('simple'::regconfig, COALESCE(description, ''::text)), 'D'::\"char\"))", stored: true
    t.date "released_on"
    t.string "series"
    t.string "edition"
    t.string "product_code"
    t.string "media"
    t.text "box_contents"
    t.text "system_requirements"
    t.string "wikidata_id"
    t.string "igdb_url"
    t.string "wikipedia_url"
    t.text "storyline"
    t.text "alternative_names"
    t.string "themes"
    t.string "game_modes"
    t.string "player_perspectives"
    t.string "engine"
    t.string "designers"
    t.string "composers"
    t.integer "critic_score"
    t.integer "critic_review_count"
    t.integer "steam_app_id"
    t.bigint "base_title_id"
    t.string "pricecharting_id"
    t.string "box_format", default: "big_box", null: false
    t.index ["base_title_id"], name: "index_titles_on_base_title_id"
    t.index ["box_format"], name: "index_titles_on_box_format"
    t.index ["genre"], name: "index_titles_on_genre"
    t.index ["name"], name: "index_titles_on_name"
    t.index ["platform"], name: "index_titles_on_platform"
    t.index ["publisher"], name: "index_titles_on_publisher"
    t.index ["release_year"], name: "index_titles_on_release_year"
    t.index ["searchable"], name: "index_titles_on_searchable", using: :gin
    t.index ["series"], name: "index_titles_on_series"
  end

  create_table "users", force: :cascade do |t|
    t.string "email"
    t.string "encrypted_password", default: "", null: false
    t.string "username", null: false
    t.boolean "superadmin", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_at"
    t.string "steam_uid"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["steam_uid"], name: "index_users_on_steam_uid", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  create_table "versions", force: :cascade do |t|
    t.string "item_type", null: false
    t.bigint "item_id", null: false
    t.string "event", null: false
    t.string "whodunnit"
    t.jsonb "object"
    t.jsonb "object_changes"
    t.datetime "created_at"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  create_table "wants", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "title_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["title_id"], name: "index_wants_on_title_id"
    t.index ["user_id", "title_id"], name: "index_wants_on_user_id_and_title_id", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "collection_items", "titles"
  add_foreign_key "collection_items", "users"
  add_foreign_key "computers", "users"
  add_foreign_key "history_time_copies", "history_time_issues", column: "issue_id"
  add_foreign_key "history_time_copies", "users"
  add_foreign_key "history_time_issues", "history_time_publications", column: "publication_id"
  add_foreign_key "title_prices", "titles"
  add_foreign_key "titles", "titles", column: "base_title_id", on_delete: :nullify
  add_foreign_key "wants", "titles"
  add_foreign_key "wants", "users"
end
