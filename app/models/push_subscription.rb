# 通知を届ける端末の宛先。ブラウザが発行する値をそのまま保存する
class PushSubscription < ApplicationRecord
  belongs_to :user

  validates :endpoint, :p256dh, :auth, presence: true
  validates :endpoint, uniqueness: true
end
