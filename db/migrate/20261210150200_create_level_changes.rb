class CreateLevelChanges < ActiveRecord::Migration[8.1]
  def change
    # いつ、どの段階からどの段階へ移ったか（成長の記録）
    create_table :level_changes do |t|
      t.references :custom_routine, null: false, foreign_key: true
      t.integer :from_level, null: false
      t.integer :to_level, null: false
      t.date :changed_on, null: false
      t.timestamps
    end
  end
end
