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

ActiveRecord::Schema[8.1].define(version: 2026_12_10_052523) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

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

  create_table "bookings", force: :cascade do |t|
    t.bigint "model_id", null: false
    t.bigint "photographer_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "requester_id"
    t.bigint "cancelled_by_id"
    t.integer "cancel_reason"
    t.datetime "cancelled_at"
    t.datetime "starts_at"
    t.datetime "ends_at"
    t.string "time_zone", default: "Mountain Time (US & Canada)", null: false
    t.string "location"
    t.boolean "chaperone", default: false, null: false
    t.string "chaperone_name"
    t.datetime "chaperone_acknowledged_at"
    t.string "planned", default: [], null: false, array: true
    t.jsonb "agreed_boundaries"
    t.date "delivery_due_on"
    t.datetime "delivered_at"
    t.string "gallery_url"
    t.datetime "delivery_seen_at"
    t.boolean "model_on_time"
    t.integer "rate_cents"
    t.integer "rate_unit"
    t.bigint "casting_call_id"
    t.index ["cancelled_by_id"], name: "index_bookings_on_cancelled_by_id"
    t.index ["casting_call_id"], name: "index_bookings_on_casting_call_id"
    t.index ["model_id"], name: "index_bookings_on_model_id"
    t.index ["photographer_id"], name: "index_bookings_on_photographer_id"
    t.index ["requester_id"], name: "index_bookings_on_requester_id"
  end

  create_table "call_applications", force: :cascade do |t|
    t.bigint "casting_call_id", null: false
    t.bigint "applicant_id", null: false
    t.text "note"
    t.integer "status", default: 0, null: false
    t.datetime "boundaries_pledged_at"
    t.bigint "booking_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["applicant_id"], name: "index_call_applications_on_applicant_id"
    t.index ["booking_id"], name: "index_call_applications_on_booking_id"
    t.index ["casting_call_id", "applicant_id"], name: "index_call_applications_on_casting_call_id_and_applicant_id", unique: true
    t.index ["casting_call_id"], name: "index_call_applications_on_casting_call_id"
  end

  create_table "casting_calls", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.text "description", null: false
    t.string "metro", null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.integer "kind", default: 0, null: false
    t.integer "spots", default: 1, null: false
    t.integer "rate_cents", null: false
    t.integer "rate_unit", default: 0, null: false
    t.string "planned", default: [], null: false, array: true
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["status", "metro", "ends_on"], name: "index_casting_calls_on_status_and_metro_and_ends_on"
    t.index ["user_id"], name: "index_casting_calls_on_user_id"
  end

  create_table "connections", force: :cascade do |t|
    t.bigint "requester_id", null: false
    t.bigint "recipient_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "responded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "boundaries_pledged_at"
    t.index "LEAST(requester_id, recipient_id), GREATEST(requester_id, recipient_id)", name: "index_connections_on_pair", unique: true
    t.index ["recipient_id"], name: "index_connections_on_recipient_id"
    t.index ["requester_id"], name: "index_connections_on_requester_id"
  end

  create_table "feedbacks", force: :cascade do |t|
    t.bigint "booking_id", null: false
    t.bigint "author_id", null: false
    t.integer "rating"
    t.text "comment"
    t.string "credited_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "endorsements", default: [], null: false, array: true
    t.index ["author_id"], name: "index_feedbacks_on_author_id"
    t.index ["booking_id", "author_id"], name: "index_feedbacks_on_booking_id_and_author_id", unique: true
    t.index ["booking_id"], name: "index_feedbacks_on_booking_id"
  end

  create_table "portfolio_images", force: :cascade do |t|
    t.bigint "profile_id", null: false
    t.boolean "preview", default: false, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["profile_id", "position"], name: "index_portfolio_images_on_profile_id_and_position"
    t.index ["profile_id"], name: "index_portfolio_images_on_profile_id"
  end

  create_table "profiles", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "display_name", null: false
    t.text "bio"
    t.string "city"
    t.string "instagram"
    t.text "boundaries"
    t.string "shoot_types", default: [], array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "metro"
    t.index ["metro"], name: "index_profiles_on_metro"
    t.index ["user_id"], name: "index_profiles_on_user_id", unique: true
  end

  create_table "safety_buddies", force: :cascade do |t|
    t.bigint "booking_id", null: false
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "contact", null: false
    t.datetime "consent_confirmed_at", null: false
    t.string "token", null: false
    t.datetime "checked_in_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["booking_id", "user_id"], name: "index_safety_buddies_on_booking_id_and_user_id", unique: true
    t.index ["booking_id"], name: "index_safety_buddies_on_booking_id"
    t.index ["token"], name: "index_safety_buddies_on_token", unique: true
    t.index ["user_id"], name: "index_safety_buddies_on_user_id"
  end

  create_table "safety_reports", force: :cascade do |t|
    t.bigint "booking_id"
    t.bigint "reporter_id", null: false
    t.text "body", null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "workshop_spot_id"
    t.datetime "reviewed_at"
    t.text "admin_note"
    t.index ["booking_id", "reporter_id"], name: "index_safety_reports_on_booking_id_and_reporter_id", unique: true
    t.index ["booking_id"], name: "index_safety_reports_on_booking_id"
    t.index ["reporter_id"], name: "index_safety_reports_on_reporter_id"
    t.index ["workshop_spot_id", "reporter_id"], name: "index_safety_reports_on_workshop_spot_id_and_reporter_id", unique: true
    t.index ["workshop_spot_id"], name: "index_safety_reports_on_workshop_spot_id"
    t.check_constraint "num_nonnulls(booking_id, workshop_spot_id) = 1", name: "safety_report_has_one_subject"
  end

  create_table "trips", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "metro", null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["metro", "ends_on"], name: "index_trips_on_metro_and_ends_on"
    t.index ["user_id"], name: "index_trips_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.integer "role", default: 0, null: false
    t.string "city"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "approval_status", default: 0, null: false
    t.string "portfolio_url"
    t.text "application_note"
    t.datetime "approved_at"
    t.datetime "age_confirmed_at"
    t.datetime "feedback_commitment_at"
    t.jsonb "boundaries", default: {}, null: false
    t.datetime "boundaries_updated_at"
    t.datetime "trips_seen_at"
    t.index ["approval_status"], name: "index_users_on_approval_status"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "workshop_feedbacks", force: :cascade do |t|
    t.bigint "workshop_spot_id", null: false
    t.bigint "author_id", null: false
    t.integer "rating", null: false
    t.text "comment", null: false
    t.string "credited_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_id"], name: "index_workshop_feedbacks_on_author_id"
    t.index ["workshop_spot_id", "author_id"], name: "index_workshop_feedbacks_on_workshop_spot_id_and_author_id", unique: true
    t.index ["workshop_spot_id"], name: "index_workshop_feedbacks_on_workshop_spot_id"
  end

  create_table "workshop_spots", force: :cascade do |t|
    t.bigint "workshop_id", null: false
    t.bigint "photographer_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["photographer_id"], name: "index_workshop_spots_on_photographer_id"
    t.index ["workshop_id", "photographer_id"], name: "index_workshop_spots_on_workshop_id_and_photographer_id", unique: true
    t.index ["workshop_id"], name: "index_workshop_spots_on_workshop_id"
  end

  create_table "workshops", force: :cascade do |t|
    t.bigint "host_id", null: false
    t.string "title", null: false
    t.text "description", null: false
    t.string "shoot_type", null: false
    t.datetime "starts_at", null: false
    t.integer "capacity", null: false
    t.decimal "price", precision: 8, scale: 2, default: "0.0", null: false
    t.string "location_area", null: false
    t.string "address", null: false
    t.text "boundaries"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status", default: 0, null: false
    t.datetime "completed_at"
    t.string "time_zone", default: "Mountain Time (US & Canada)", null: false
    t.index ["host_id"], name: "index_workshops_on_host_id"
    t.index ["status"], name: "index_workshops_on_status"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "bookings", "casting_calls"
  add_foreign_key "bookings", "users", column: "cancelled_by_id"
  add_foreign_key "bookings", "users", column: "model_id"
  add_foreign_key "bookings", "users", column: "photographer_id"
  add_foreign_key "bookings", "users", column: "requester_id"
  add_foreign_key "call_applications", "bookings"
  add_foreign_key "call_applications", "casting_calls"
  add_foreign_key "call_applications", "users", column: "applicant_id"
  add_foreign_key "casting_calls", "users"
  add_foreign_key "connections", "users", column: "recipient_id"
  add_foreign_key "connections", "users", column: "requester_id"
  add_foreign_key "feedbacks", "bookings"
  add_foreign_key "feedbacks", "users", column: "author_id"
  add_foreign_key "portfolio_images", "profiles"
  add_foreign_key "profiles", "users"
  add_foreign_key "safety_buddies", "bookings"
  add_foreign_key "safety_buddies", "users"
  add_foreign_key "safety_reports", "bookings"
  add_foreign_key "safety_reports", "users", column: "reporter_id"
  add_foreign_key "safety_reports", "workshop_spots"
  add_foreign_key "trips", "users"
  add_foreign_key "workshop_feedbacks", "users", column: "author_id"
  add_foreign_key "workshop_feedbacks", "workshop_spots"
  add_foreign_key "workshop_spots", "users", column: "photographer_id"
  add_foreign_key "workshop_spots", "workshops"
  add_foreign_key "workshops", "users", column: "host_id"
end
