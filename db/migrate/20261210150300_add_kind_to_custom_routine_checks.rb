class AddKindToCustomRoutineChecks < ActiveRecord::Migration[8.1]
  def change
    # full: 基本の行動 / minimum: 最小の行動。これまでの記録はすべて full になる
    add_column :custom_routine_checks, :kind, :string, null: false, default: "full"
    add_column :custom_routine_checks, :level_number, :integer # そのときの段階（段階がなければ空）
    add_check_constraint :custom_routine_checks, "kind IN ('full', 'minimum')", name: "custom_routine_checks_kind"
  end
end
