class CreateWeeklyInsights < ActiveRecord::Migration[8.1]
  # 週のふりかえりの文章。1人につき1週に1つだけ作って使い回す
  def change
    create_table :weekly_insights do |t|
      t.references :user, null: false, foreign_key: true
      t.date :week_start, null: false
      t.text :body, null: false
      t.string :source, null: false
      t.datetime :created_at, null: false
    end
    add_index :weekly_insights, %i[user_id week_start], unique: true
  end
end
