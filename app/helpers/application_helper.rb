module ApplicationHelper
  # ヘッダー表示用のユーザー名
  def current_user_name
    return unless current_user

    UserPresenter.new(current_user).full_name
  end

  # 広告枠を出すか。設定が有効で、かつ「広告なし」を持っていないユーザーにだけ出す
  def ad_slots_visible?
    Rails.configuration.x.ad_slots && !current_user&.ad_free?
  end

  # フラッシュの種類を、.toast のバリアント(CSSクラス)に変換する。未知の種類は成功扱い
  def flash_class(message_type)
    { "notice" => "toast-success", "alert" => "toast-error" }.fetch(message_type.to_s, "toast-success")
  end
end
