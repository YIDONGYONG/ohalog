# 「自分のルーティン」。基本の4つ（Routine）とは別に持ち、レベルや週ごとの判定には影響しない
class CreateCustomRoutines < ActiveRecord::Migration[8.1]
  def change
    create_table :custom_routines do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :icon, null: false
      t.integer :minutes # 目安の時間（分）。表示だけで、タイマーにはまだ使わない
      t.timestamps
    end

    # 1日1回のチェック。同じ日に重複して記録されない
    create_table :custom_routine_checks do |t|
      t.references :custom_routine, null: false, foreign_key: true
      t.date :checked_on, null: false
      t.timestamps
    end
    add_index :custom_routine_checks, %i[custom_routine_id checked_on], unique: true
  end
end
