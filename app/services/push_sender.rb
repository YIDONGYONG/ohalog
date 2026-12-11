# Web Push の送信口。鍵（VAPID）が未設定の環境では、何も送らず安全に無効になる。
# 送信は1か所に集めてあるので、テストでは差し替えられる。
class PushSender
  # 鍵の発行と設定方法は README の「朝の通知」を参照（鍵はコードに書かず環境変数で渡す）
  def self.public_key = ENV["VAPID_PUBLIC_KEY"].presence
  def self.configured? = public_key.present? && ENV["VAPID_PRIVATE_KEY"].present?

  # 1つの宛先に送る。届いたら true。宛先がもう無効（端末で通知を切った等）なら削除して false
  def deliver(subscription, title:, body:, path:)
    return false unless self.class.configured?

    WebPush.payload_send(
      message: { title: title, body: body, path: path }.to_json,
      endpoint: subscription.endpoint, p256dh: subscription.p256dh, auth: subscription.auth,
      vapid: { subject: "mailto:#{Rails.configuration.x.contact_email.presence || 'noreply@example.com'}",
               public_key: ENV["VAPID_PUBLIC_KEY"], private_key: ENV["VAPID_PRIVATE_KEY"] }
    )
    true
  rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription, WebPush::Unauthorized
    subscription.destroy
    false
  rescue WebPush::Error => e
    Rails.logger.warn("push failed: #{e.class}")
    false
  end
end
