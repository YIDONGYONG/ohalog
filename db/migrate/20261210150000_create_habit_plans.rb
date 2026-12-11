class CreateHabitPlans < ActiveRecord::Migration[8.1]
  def change
    # SMART の質問への答え。習慣そのもの（名前・曜日・時間帯）は custom_routines が持つ。目標名以外はすべて任意
    create_table :habit_plans do |t|
      t.references :custom_routine, null: false, foreign_key: true, index: { unique: true }
      t.string :behavior        # S: 具体的に何をするか
      t.string :measure         # M: できたと言える基準
      t.string :minimum_action  # A: 忙しい日の最小の行動
      t.integer :daily_minutes  # A: 1日に使える時間
      t.string :reason          # R: 大切な理由
      t.string :place
      t.date :starts_on         # T: 始める日
      t.date :review_on         # T: 見直す日
      t.boolean :ai_used, null: false, default: false
      t.timestamps
    end
  end
end
