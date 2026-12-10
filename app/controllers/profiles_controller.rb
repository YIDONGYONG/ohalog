# プロフィール画面。ログアウトの入口をここにまとめる（下部タブの4つ目）
class ProfilesController < ApplicationController
  def show
    @stats = PersonalStats.new(current_user, period: params[:days])
  end
end
