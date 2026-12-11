class AddDeadlineOnToCustomRoutines < ActiveRecord::Migration[8.1]
  def change
    # 目標の期限。決めなくてもよい
    add_column :custom_routines, :deadline_on, :date
  end
end
