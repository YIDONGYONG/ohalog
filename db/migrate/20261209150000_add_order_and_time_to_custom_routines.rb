# 自分のルーティンに「並び順」と「時間帯」を持たせる。
# 並び順は小さい順（同じなら作った順）。時間帯の既定は「いつでも」で、既存の習慣は今まで通り表示される。
class AddOrderAndTimeToCustomRoutines < ActiveRecord::Migration[8.1]
  def change
    add_column :custom_routines, :position, :integer, null: false, default: 0
    add_column :custom_routines, :time_of_day, :string, null: false, default: "anytime"
  end
end
