class CreateMoodChecks < ActiveRecord::Migration[8.1]
  def change
    create_table :mood_checks do |t|
      t.references :user, null: false, foreign_key: true
      t.date :checked_on, null: false
      t.integer :feeling, null: false
      t.timestamps
    end
    add_index :mood_checks, [ :user_id, :checked_on ], unique: true
  end
end
