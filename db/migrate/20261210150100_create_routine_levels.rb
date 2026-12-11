class CreateRoutineLevels < ActiveRecord::Migration[8.1]
  def change
    # 目標ごとの8段階
    create_table :routine_levels do |t|
      t.references :custom_routine, null: false, foreign_key: true, index: false
      t.integer :level_number, null: false
      t.string :action_title, null: false
      t.text :action_description
      t.string :minimum_action, null: false
      t.decimal :target_value, precision: 12, scale: 2
      t.string :target_unit
      t.integer :estimated_minutes
      t.string :completion_condition
      t.timestamps
    end
    add_index :routine_levels, %i[custom_routine_id level_number], unique: true
    add_check_constraint :routine_levels, "level_number BETWEEN 1 AND 8", name: "routine_levels_level_number_range"
  end
end
