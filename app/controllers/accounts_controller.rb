# アカウントの削除（ストア要件: アプリ内から、利用者自身が削除できること）
# 取り返しがつかないので、確認画面で「削除」と入力してもらってから消す
class AccountsController < ApplicationController
  CONFIRM_WORD = "削除".freeze

  # 確認画面
  def show
    @confirm_word = CONFIRM_WORD
  end

  # 本当に削除する。記録は User の dependent: :destroy で一緒に消える
  def destroy
    if params[:confirmation].to_s.strip == CONFIRM_WORD
      current_user.destroy!
      reset_session
      redirect_to root_path, notice: t(".success"), status: :see_other
    else
      @confirm_word = CONFIRM_WORD
      flash.now[:alert] = t(".mismatch", word: CONFIRM_WORD)
      render :show, status: :unprocessable_entity
    end
  end
end
