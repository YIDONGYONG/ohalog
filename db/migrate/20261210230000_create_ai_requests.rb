class CreateAiRequests < ActiveRecord::Migration[8.1]
  # AI を何回使ったか。使える回数の判定と、費用の上限に使う（送った内容は保存しない）
  def change
    create_table :ai_requests do |t|
      t.references :user, null: false, foreign_key: true
      t.string :kind, null: false
      t.boolean :succeeded, null: false, default: false
      t.datetime :created_at, null: false
    end
    add_index :ai_requests, %i[kind created_at]
  end
end
