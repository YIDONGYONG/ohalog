# 3日続いた日に、一度だけ Google Play の評価をお願いする（うれしいときにお願いする）。
# ゲストはサンプルの記録で続いて見えるので出さない。お礼の特典はつけない（ストアの規約）
class ReviewPrompt
  STREAK_DAYS = 3

  def initialize(user, today: Date.current)
    @user = user
    @today = today
  end

  def self.store_url
    package = ENV["GOOGLE_PLAY_PACKAGE_NAME"].presence
    package && "https://play.google.com/store/apps/details?id=#{CGI.escape(package)}"
  end

  def due?
    return false unless self.class.store_url
    return false if @user.guest? || @user.review_asked_at

    dates = @user.practiced_dates.to_set
    STREAK_DAYS.times.all? { |back| dates.include?(@today - back) }
  end

  def shown! = @user.update_columns(review_asked_at: Time.current)
end
