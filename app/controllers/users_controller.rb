class UsersController < ApplicationController
  skip_before_action :require_login, only: %i[new create]

  # ユーザー登録画面
  def new
    @user = User.new
  end

  # ユーザー登録処理（成功したらそのままログイン）。ゲストなら、いまの記録を引き継ぐ
  def create
    if current_user&.guest?
      @user = User.find(current_user.id)
      # 姓は聞かないので、ゲスト用の「ゲスト」が残らないように空にする
      saved = GuestUpgrade.new(@user).apply({ last_name: "" }.merge(user_params.to_h.symbolize_keys))
    else
      @user = User.new(user_params)
      saved = @user.save
    end

    if saved
      reset_session # 登録前のセッションを引き継がない（セッション固定攻撃への対策）
      session[:user_id] = @user.id
      redirect_to root_path, notice: t(".success")
    else
      flash.now[:alert] = t(".failure")
      render :new, status: :unprocessable_entity
    end
  end

  private

  # 許可するパラメータ
  def user_params
    params.require(:user).permit(:first_name, :last_name, :email, :password, :password_confirmation)
  end
end
