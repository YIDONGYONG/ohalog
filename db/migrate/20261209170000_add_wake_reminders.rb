# 起きる時間に合わせた朝の通知（Web Push）。
#   users.wake_minutes      : 起きる時間（0時からの分。未設定なら通知しない）
#   users.reminded_on       : 最初の通知を送った日（同じ日に2回送らない）
#   users.followed_up_on    : やさしい再通知を送った日
#   push_subscriptions      : 端末ごとの通知の宛先（1人が複数端末でもよい）
class AddWakeReminders < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :wake_minutes, :integer
    add_column :users, :reminded_on, :date
    add_column :users, :followed_up_on, :date

    create_table :push_subscriptions do |t|
      t.references :user, null: false, foreign_key: true
      t.text :endpoint, null: false
      t.string :p256dh, null: false
      t.string :auth, null: false
      t.timestamps
    end
    add_index :push_subscriptions, :endpoint, unique: true
  end
end
