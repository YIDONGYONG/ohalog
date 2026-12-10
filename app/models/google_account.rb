# Google の本人情報から、ログインするユーザーを決める。
class GoogleAccount
  def initialize(claims)
    @uid = claims.fetch("sub")
    @email = claims.fetch("email")
    @claims = claims
  end

  # この Google アカウントのユーザー。いなければ作る。
  # 同じメールの登録がすでにあるときは nil（このアプリはメールの本人確認をしていないので、自動では結びつけない。
  # 先に誰かが他人のメールで登録していた場合に、本人がそのアカウントに入ってしまうのを防ぐ）
  # guest を渡すと、新しく作る代わりに、そのゲストの記録を引き継ぐ
  def find_or_create_user(guest: nil)
    User.find_by(google_uid: @uid) || (create_user(guest) unless User.where("LOWER(email) = ?", @email.downcase).exists?)
  rescue ActiveRecord::RecordNotUnique
    User.find_by(google_uid: @uid) # 同時に2回戻ってきても、1人にそろえる
  end

  # ログイン中の本人が、自分のアカウントに結びつける。別の人が使っている Google アカウントなら false
  def link(user)
    return false if User.where(google_uid: @uid).where.not(id: user.id).exists?

    user.update_columns(google_uid: @uid, updated_at: Time.current)
    true
  rescue ActiveRecord::RecordNotUnique
    false
  end

  private

  # パスワードでは入れないよう、誰も知らない長い文字列を入れておく
  def create_user(guest)
    last_name, first_name = names
    attributes = { google_uid: @uid, email: @email, last_name: last_name, first_name: first_name, password: SecureRandom.base58(32) }
    return User.create!(attributes) unless guest

    guest if GuestUpgrade.new(guest).apply(attributes)
  end

  # 姓と名がそろわない Google アカウントもあるので、足りないときは「○○ さん」にする
  def names
    parts = [ @claims["family_name"], @claims["given_name"] ].compact_blank
    parts = [ @claims["name"].presence || I18n.t("google_sessions.fallback_name"), I18n.t("google_sessions.honorific") ] if parts.size < 2
    parts.map { |part| part.first(255) }
  end
end
