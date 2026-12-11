# 画面の言語を切り替える。ログインしていなくても使える
class LocalesController < ApplicationController
  skip_before_action :require_login

  def update
    locale = params[:locale].to_s
    if LocaleChoice::SUPPORTED.include?(locale)
      cookies.permanent[:locale] = { value: locale, same_site: :lax }
      current_user&.update_columns(locale: locale)
    end
    redirect_back_or_to root_path, status: :see_other, allow_other_host: false
  end
end
