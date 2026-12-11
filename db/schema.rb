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

ActiveRecord::Schema[8.1].define(version: 2026_12_11_070000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "activity_logs", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "level", null: false
    t.string "activity_key", null: false
    t.integer "kind", null: false
    t.integer "target_seconds"
    t.integer "actual_seconds", default: 0, null: false
    t.datetime "started_at", null: false
    t.datetime "completed_at", null: false
    t.boolean "completed_fully", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "activity_key", "completed_at"], name: "idx_on_user_id_activity_key_completed_at_b38c9a0375"
    t.index ["user_id", "completed_at"], name: "index_activity_logs_on_user_id_and_completed_at"
    t.index ["user_id"], name: "index_activity_logs_on_user_id"
  end

  create_table "ai_requests", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "kind", null: false
    t.boolean "succeeded", default: false, null: false
    t.datetime "created_at", null: false
    t.index ["kind", "created_at"], name: "index_ai_requests_on_kind_and_created_at"
    t.index ["user_id"], name: "index_ai_requests_on_user_id"
  end

  create_table "attendances", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "attended_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "attended_on"], name: "index_attendances_on_user_id_and_attended_on", unique: true
    t.index ["user_id"], name: "index_attendances_on_user_id"
  end

  create_table "coach_messages", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "for_date", null: false
    t.text "body", null: false
    t.string "source", default: "ai", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "locale", default: "ja", null: false
    t.index ["user_id", "for_date", "locale"], name: "index_coach_messages_on_user_id_and_for_date_and_locale", unique: true
    t.index ["user_id"], name: "index_coach_messages_on_user_id"
  end

  create_table "custom_routine_checks", force: :cascade do |t|
    t.bigint "custom_routine_id", null: false
    t.date "checked_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "kind", default: "full", null: false
    t.integer "level_number"
    t.index ["custom_routine_id", "checked_on"], name: "idx_on_custom_routine_id_checked_on_cd0535858a", unique: true
    t.index ["custom_routine_id"], name: "index_custom_routine_checks_on_custom_routine_id"
    t.check_constraint "kind::text = ANY (ARRAY['full'::character varying::text, 'minimum'::character varying::text])", name: "custom_routine_checks_kind"
  end

  create_table "custom_routines", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "icon", null: false
    t.integer "minutes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "weekdays", default: [0, 1, 2, 3, 4, 5, 6], null: false, array: true
    t.integer "position", default: 0, null: false
    t.string "time_of_day", default: "anytime", null: false
    t.string "preset_key"
    t.integer "step", default: 1, null: false
    t.date "step_started_on"
    t.string "cue"
    t.datetime "archived_at"
    t.date "deadline_on"
    t.integer "cups", default: 0, null: false
    t.date "cups_on"
    t.integer "alarm_times", default: [], null: false, array: true
    t.datetime "alarmed_at"
    t.index ["user_id"], name: "index_custom_routines_on_user_id"
  end

  create_table "diary_entries", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "written_on", null: false
    t.string "body", limit: 100, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "written_on"], name: "index_diary_entries_on_user_id_and_written_on", unique: true
  end

  create_table "habit_plans", force: :cascade do |t|
    t.bigint "custom_routine_id", null: false
    t.string "behavior"
    t.string "measure"
    t.string "minimum_action"
    t.integer "daily_minutes"
    t.string "reason"
    t.string "place"
    t.date "starts_on"
    t.date "review_on"
    t.boolean "ai_used", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["custom_routine_id"], name: "index_habit_plans_on_custom_routine_id", unique: true
  end

  create_table "level_changes", force: :cascade do |t|
    t.bigint "custom_routine_id", null: false
    t.integer "from_level", null: false
    t.integer "to_level", null: false
    t.date "changed_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["custom_routine_id"], name: "index_level_changes_on_custom_routine_id"
  end

  create_table "mood_checks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "checked_on", null: false
    t.integer "feeling", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "checked_on"], name: "index_mood_checks_on_user_id_and_checked_on", unique: true
    t.index ["user_id"], name: "index_mood_checks_on_user_id"
  end

  create_table "progress_logs", force: :cascade do |t|
    t.bigint "smart_goal_id", null: false
    t.decimal "value", precision: 12, scale: 2, null: false
    t.date "recorded_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["smart_goal_id", "recorded_at"], name: "index_progress_logs_on_smart_goal_id_and_recorded_at", unique: true
  end

  create_table "push_subscriptions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "endpoint", null: false
    t.string "p256dh", null: false
    t.string "auth", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["endpoint"], name: "index_push_subscriptions_on_endpoint", unique: true
    t.index ["user_id"], name: "index_push_subscriptions_on_user_id"
  end

  create_table "routine_levels", force: :cascade do |t|
    t.bigint "custom_routine_id", null: false
    t.integer "level_number", null: false
    t.string "action_title", null: false
    t.text "action_description"
    t.string "minimum_action", null: false
    t.decimal "target_value", precision: 12, scale: 2
    t.string "target_unit"
    t.integer "estimated_minutes"
    t.string "completion_condition"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["custom_routine_id", "level_number"], name: "index_routine_levels_on_custom_routine_id_and_level_number", unique: true
    t.check_constraint "level_number >= 1 AND level_number <= 8", name: "routine_levels_level_number_range"
  end

  create_table "routine_logs", force: :cascade do |t|
    t.bigint "routine_id", null: false
    t.date "recorded_on", null: false
    t.boolean "achieved", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "completed_fully", default: true, null: false
    t.index ["routine_id", "recorded_on"], name: "index_routine_logs_on_routine_id_and_recorded_on", unique: true
    t.index ["routine_id"], name: "index_routine_logs_on_routine_id"
  end

  create_table "routines", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "category", null: false
    t.integer "current_level", default: 1, null: false
    t.date "last_recorded_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "category"], name: "index_routines_on_user_id_and_category", unique: true
    t.index ["user_id"], name: "index_routines_on_user_id"
  end

  create_table "smart_goals", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.decimal "start_value", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "target_value", precision: 12, scale: 2, null: false
    t.string "unit", null: false
    t.date "start_date", null: false
    t.date "deadline", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_smart_goals_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "level", default: 1, null: false
    t.integer "rest_tickets", default: 2, null: false
    t.date "rest_tickets_refilled_on"
    t.boolean "guest", default: false, null: false
    t.boolean "ad_free", default: false, null: false
    t.integer "wake_minutes"
    t.date "reminded_on"
    t.date "followed_up_on"
    t.string "google_uid"
    t.datetime "premium_until"
    t.string "premium_plan"
    t.string "play_purchase_token"
    t.datetime "premium_checked_at"
    t.string "locale"
    t.datetime "premium_offered_at"
    t.datetime "review_asked_at"
    t.date "diary_skipped_on"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["google_uid"], name: "index_users_on_google_uid", unique: true
    t.index ["play_purchase_token"], name: "index_users_on_play_purchase_token", unique: true
  end

  create_table "visions", force: :cascade do |t|
    t.string "title"
    t.bigint "user_id", null: false
    t.text "content"
    t.date "target_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "achieved_at"
    t.boolean "top_priority", default: false, null: false
    t.string "measure"
    t.string "first_step"
    t.string "reason"
    t.index ["user_id"], name: "index_visions_on_user_id"
  end

  create_table "weekly_insights", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "week_start", null: false
    t.text "body", null: false
    t.string "source", null: false
    t.datetime "created_at", null: false
    t.string "locale", default: "ja", null: false
    t.index ["user_id", "week_start", "locale"], name: "index_weekly_insights_on_user_id_and_week_start_and_locale", unique: true
    t.index ["user_id"], name: "index_weekly_insights_on_user_id"
  end

  create_table "weekly_reviews", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "week_start", null: false
    t.integer "clear_days", null: false
    t.string "outcome", null: false
    t.integer "level_before", null: false
    t.integer "level_after", null: false
    t.datetime "acknowledged_at"
    t.datetime "responded_at"
    t.boolean "accepted"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "week_start"], name: "index_weekly_reviews_on_user_id_and_week_start", unique: true
    t.index ["user_id"], name: "index_weekly_reviews_on_user_id"
  end

  add_foreign_key "activity_logs", "users"
  add_foreign_key "ai_requests", "users"
  add_foreign_key "attendances", "users"
  add_foreign_key "coach_messages", "users"
  add_foreign_key "custom_routine_checks", "custom_routines"
  add_foreign_key "custom_routines", "users"
  add_foreign_key "diary_entries", "users"
  add_foreign_key "habit_plans", "custom_routines"
  add_foreign_key "level_changes", "custom_routines"
  add_foreign_key "mood_checks", "users"
  add_foreign_key "progress_logs", "smart_goals"
  add_foreign_key "push_subscriptions", "users"
  add_foreign_key "routine_levels", "custom_routines"
  add_foreign_key "routine_logs", "routines"
  add_foreign_key "routines", "users"
  add_foreign_key "smart_goals", "users"
  add_foreign_key "visions", "users"
  add_foreign_key "weekly_insights", "users"
  add_foreign_key "weekly_reviews", "users"
end
