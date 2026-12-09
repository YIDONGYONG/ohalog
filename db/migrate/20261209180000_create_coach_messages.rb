# AIコーチの「今日のひとこと」。1人1日1件だけ作り、同じ日は使い回す（費用を抑えるため）。
#   source: "ai"（AIが作った）/ "fallback"（AIが使えないときの定型文）
class CreateCoachMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :coach_messages do |t|
      t.references :user, null: false, foreign_key: true
      t.date :for_date, null: false
      t.text :body, null: false
      t.string :source, null: false, default: "ai"
      t.timestamps
    end
    add_index :coach_messages, %i[user_id for_date], unique: true
  end
end
