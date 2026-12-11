# 有料プラン。product_id は Play Console に登録する定期購入の ID と同じにする。
# 画面の金額は表示用で、実際の請求額は Play Console の設定で決まる。
class PremiumPlan
  ALL = {
    "monthly" => { product_id: "premium_monthly", yen: 600 },
    "yearly" => { product_id: "premium_yearly", yen: 4800 }
  }.freeze
  # 年額を選ぶと、月額を12回払うより安くなる分
  YEARLY_SAVING_YEN = ALL["monthly"][:yen] * 12 - ALL["yearly"][:yen]

  # 年額を、1か月あたりにならした金額
  YEARLY_PER_MONTH_YEN = ALL["yearly"][:yen] / 12

  # はじめての人の無料期間（日）。実際の無料期間は、Play Console で各定期購入に同じ日数の「無料トライアル」の特典を作って決まる
  TRIAL_DAYS = 7

  # 利用者が定期購入を解約・変更する、Google Play の画面
  MANAGE_URL = "https://play.google.com/store/account/subscriptions"

  def self.key_for(product_id) = ALL.find { |_, plan| plan[:product_id] == product_id }&.first
end
