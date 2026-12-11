class AddPremiumToUsers < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.datetime :premium_until
      t.string :premium_plan
      t.string :play_purchase_token
      t.datetime :premium_checked_at
    end
    # 1つの購入は、1つのアカウントにだけ結びつける
    add_index :users, :play_purchase_token, unique: true
  end
end
