# はじめての習慣を作った直後に、一度だけ無料体験を案内する。
# 買えない状態（ゲスト・Google Play 未設定）の人には出さない。前からの利用者にも出さないように、作ったばかりのときに限る
class PremiumOffer
  JUST_CREATED = 10.minutes

  def initialize(user, now: Time.current)
    @user = user
    @now = now
  end

  def due?
    return false unless GooglePlayBilling.configured?
    return false if @user.guest? || @user.premium_offered_at || @user.premium_until || @user.ad_free?

    habits = @user.custom_routines.limit(2).to_a
    habits.size == 1 && habits.first.created_at > @now - JUST_CREATED
  end

  def shown! = @user.update_columns(premium_offered_at: @now)
end
