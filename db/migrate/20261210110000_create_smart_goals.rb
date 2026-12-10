# 数値の目標と期限から「ペースライン」を引いて、進み具合を比べる。
#   smart_goals   : 開始値 → 目標値を、開始日 → 期限で達成する計画
#   progress_logs : その日までの「累計の数値」。1日1件（同じ日に入れ直すと上書き）
class CreateSmartGoals < ActiveRecord::Migration[8.1]
  def change
    create_table :smart_goals do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.decimal :start_value, precision: 12, scale: 2, null: false, default: 0
      t.decimal :target_value, precision: 12, scale: 2, null: false
      t.string :unit, null: false
      t.date :start_date, null: false
      t.date :deadline, null: false
      t.timestamps
    end

    create_table :progress_logs do |t|
      t.references :smart_goal, null: false, foreign_key: true, index: false
      t.decimal :value, precision: 12, scale: 2, null: false
      t.date :recorded_at, null: false
      t.timestamps
    end
    add_index :progress_logs, %i[smart_goal_id recorded_at], unique: true
  end
end
