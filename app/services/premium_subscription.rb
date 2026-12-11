# 購入の確認結果を、ユーザーに反映する
class PremiumSubscription
  # 期限が切れたあと、更新されていないかを確かめ直す間隔
  RECHECK_AFTER = 6.hours

  def initialize(user, billing: GooglePlayBilling.new)
    @user = user
    @billing = billing
  end

  # 端末から届いた購入を確かめて反映する。:ok / :invalid / :taken
  def apply(token, now: Time.current)
    subscription = @billing.fetch(token)
    return :invalid unless subscription
    return :taken if User.where(play_purchase_token: token).where.not(id: @user.id).exists?

    @user.update!(premium_until: subscription.expires_at, premium_plan: subscription.plan, play_purchase_token: token, premium_checked_at: now)
    @billing.acknowledge(subscription, token) if subscription.needs_acknowledgement
    :ok
  rescue ActiveRecord::RecordNotUnique
    :taken
  end

  # 自動更新されていれば期限が延びる。確かめられなくても、いまの状態は変えない
  def refresh_if_lapsed(now: Time.current)
    return unless @user.play_purchase_token && !@user.premium?(now)
    return if @user.premium_checked_at && @user.premium_checked_at > now - RECHECK_AFTER

    @user.update_columns(premium_checked_at: now)
    apply(@user.play_purchase_token, now: now)
  end
end
