# 自分のルーティンを「やる曜日」で指定できるようにする。0=日曜 … 6=土曜（Date#wday と同じ）。
# 既存の習慣は毎日やる扱いのままにするため、デフォルトは全曜日。
class AddWeekdaysToCustomRoutines < ActiveRecord::Migration[8.1]
  def change
    add_column :custom_routines, :weekdays, :integer, array: true, null: false, default: [ 0, 1, 2, 3, 4, 5, 6 ]
  end
end
