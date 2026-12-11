class AddWaterCupsAndAlarmsToCustomRoutines < ActiveRecord::Migration[8.1]
  def change
    # 水の習慣で、cups_on の日に飲んだ杯数（日が変われば0から）
    add_column :custom_routines, :cups, :integer, default: 0, null: false
    add_column :custom_routines, :cups_on, :date
    # アラームの時刻（0時からの分）。空ならアラームなし。alarmed_at は最後に通知した時刻
    add_column :custom_routines, :alarm_times, :integer, array: true, default: [], null: false
    add_column :custom_routines, :alarmed_at, :datetime
  end
end
