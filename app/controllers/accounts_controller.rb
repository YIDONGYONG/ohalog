# アカウントの削除（ストア要件: アプリ内から、利用者自身が削除できること）
# 取り返しがつかないので、確認画面で「削除」と入力してもらってから消す
class AccountsController < ApplicationController
  # 確認画面
  def show
    @confirm_word = confirm_word
  end

  # 本当に削除する。記録は User の dependent: :destroy で一緒に消える
  def destroy
    if params[:confirmation].to_s.strip.casecmp?(confirm_word)
      current_user.destroy!
      reset_session
      redirect_to root_path, notice: t(".success"), status: :see_other
    else
      @confirm_word = confirm_word
      flash.now[:alert] = t(".mismatch", word: confirm_word)
      render :show, status: :unprocessable_entity
    end
  end

  private

  # 確認のために入力してもらう言葉（言語ごと）
  def confirm_word = t("accounts.confirm_word")
end
