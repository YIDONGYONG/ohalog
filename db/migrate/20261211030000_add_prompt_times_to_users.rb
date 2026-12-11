# 一度だけ見せる案内（体験の案内・評価のお願い）を、いつ見せたか
class AddPromptTimesToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :premium_offered_at, :datetime
    add_column :users, :review_asked_at, :datetime
  end
end
