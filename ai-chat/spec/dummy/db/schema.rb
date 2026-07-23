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

ActiveRecord::Schema[7.2].define(version: 2026_07_15_120200) do
  create_table "ai_widget_audit_logs", force: :cascade do |t|
    t.string "tenant_key"
    t.string "identity_key", null: false
    t.string "action_name", null: false
    t.json "params"
    t.json "result"
    t.datetime "created_at", precision: nil, null: false
    t.index ["identity_key"], name: "index_ai_widget_audit_logs_on_identity_key"
    t.index ["tenant_key"], name: "index_ai_widget_audit_logs_on_tenant_key"
  end

  create_table "ai_widget_conversations", force: :cascade do |t|
    t.string "tenant_key"
    t.string "identity_key", null: false
    t.datetime "created_at", precision: nil, null: false
    t.index ["identity_key"], name: "index_ai_widget_conversations_on_identity_key"
    t.index ["tenant_key"], name: "index_ai_widget_conversations_on_tenant_key"
  end

  create_table "ai_widget_messages", force: :cascade do |t|
    t.integer "conversation_id", null: false
    t.string "role", null: false
    t.text "content"
    t.datetime "created_at", precision: nil, null: false
    t.index ["conversation_id"], name: "index_ai_widget_messages_on_conversation_id"
  end

  add_foreign_key "ai_widget_messages", "ai_widget_conversations", column: "conversation_id"
end
