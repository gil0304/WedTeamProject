# Database schema. 本番（Supabase）の表は db/supabase_schema.sql と同じ形にそろえてある。
# ローカルで確かめるときだけ、rake db:schema:load でこの定義から作る。
# （db:migrate は使わない。ここに書いた表だけを作り直す）

ActiveRecord::Schema.define(version: 2) do
  # グループ（コードで参加する単位）
  create_table "groups", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string   "name",       null: false
    t.string   "code",       null: false
    t.string   "created_by", null: false
    t.datetime "created_at", null: false, default: -> { "now()" }
    t.index ["code"], name: "index_groups_on_code", unique: true
  end

  # メッセージ（1人1つ。書き直すと置き換わる）
  create_table "messages", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid     "group_id",    null: false
    t.string   "author_name", null: false
    t.string   "kind",        null: false, default: "text"
    t.text     "body"
    t.text     "audio_url"
    t.datetime "created_at",  null: false, default: -> { "now()" }
    t.index ["group_id", "author_name"], name: "index_messages_on_group_id_and_author_name", unique: true
    t.index ["group_id"], name: "index_messages_on_group_id"
  end

  # 寄せ書き（集まった！で作られる。グループにつき1つ。id は NFC タグの URL に入る）
  create_table "cards", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid     "group_id",   null: false
    t.string   "title",      null: false
    t.string   "shape",      null: false, default: "letter"
    t.string   "color",      null: false, default: "pink"
    t.jsonb    "layout",     null: false, default: []
    t.datetime "created_at", null: false, default: -> { "now()" }
    t.index ["group_id"], name: "index_cards_on_group_id", unique: true
  end

  add_foreign_key "messages", "groups", on_delete: :cascade
  add_foreign_key "cards", "groups", on_delete: :cascade
end
