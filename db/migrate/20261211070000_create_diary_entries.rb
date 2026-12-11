class CreateDiaryEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :diary_entries do |t|
      # 一覧と思い出は (user_id, written_on) で引くので、user_id だけの索引は作らない
      t.references :user, null: false, foreign_key: true, index: false
      t.date :written_on, null: false
      t.string :body, null: false, limit: 100
      t.timestamps
      t.index %i[user_id written_on], unique: true
    end
    # 「今日は書かない」を選んだ日
    add_column :users, :diary_skipped_on, :date
  end
end
