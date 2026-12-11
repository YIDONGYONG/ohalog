# ゲストが登録したら、本人が作った習慣と記録をそのまま引き継ぐ。
# 体験用に最初から入っていたサンプルの記録は、本物の記録に混ざらないように消す。
class GuestUpgrade
  SAMPLE_VISIONS = [ %w[vision_title vision_content], %w[done_title done_content] ].freeze

  # user は、ログイン中の本人を読み直したもの（失敗しても、画面で使っている current_user が書き換わらないように）
  def initialize(user)
    @user = user
  end

  # 登録できたら true。入力に問題があれば false（理由は user.errors）。そのときは何も変えない
  def apply(attributes, require_password: true)
    @user.assign_attributes(attributes.to_h.symbolize_keys.merge(guest: false))
    valid = @user.valid?
    # 空のパスワードは has_secure_password が黙って無視し、誰も知らないゲスト用のままになる
    if require_password && attributes.to_h.symbolize_keys[:password].blank?
      @user.errors.add(:password, :blank)
      valid = false
    end
    return false unless valid

    User.transaction do
      remove_samples
      @user.save!
    end
    true
  rescue ActiveRecord::RecordNotUnique
    @user.errors.add(:email, :taken)
    false
  end

  private

  # サンプルの記録は、すべてゲストを作った日より前の日付で入っている
  def remove_samples
    RoutineLog.where(routine_id: @user.routines.select(:id), recorded_on: ...@user.created_at.to_date).delete_all
    @user.routines.reload.each do |routine|
      latest = routine.logs.maximum(:recorded_on)
      latest ? routine.update_columns(last_recorded_on: latest) : routine.destroy!
    end
    @user.weekly_reviews.delete_all
    remove_sample_visions
    @user.level = 1 if @user.routines.reload.empty?
  end

  # 題名と内容がサンプルのままのものだけ消す（本人が書き直したものは残す）
  def remove_sample_visions
    I18n.available_locales.product(SAMPLE_VISIONS).each do |locale, (title, content)|
      @user.visions.where(title: I18n.t("guest_sample.#{title}", locale: locale),
                          content: I18n.t("guest_sample.#{content}", locale: locale)).destroy_all
    end
  end
end
