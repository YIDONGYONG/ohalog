# ゲストログインで作った使い捨てユーザーの目印。掃除の対象を、登録ユーザーと確実に区別する
class AddGuestToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :guest, :boolean, default: false, null: false
  end
end
