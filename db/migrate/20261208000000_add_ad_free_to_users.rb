# 「広告なし」の権利。購入が済んだユーザーだけ true にする（購入の仕組みは配信段階で接続する）
class AddAdFreeToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :ad_free, :boolean, default: false, null: false
  end
end
