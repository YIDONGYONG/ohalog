class CreateAttendances < ActiveRecord::Migration[8.1]
  def change
    create_table :attendances do |t|
      t.references :user, null: false, foreign_key: true
      t.date :attended_on, null: false
      t.timestamps
    end
    add_index :attendances, [ :user_id, :attended_on ], unique: true
  end
end
