class UserPresenter
    def initialize(user)
      @user = user
    end

    # 姓名を整形して返す
    def full_name
      # ゲストの名前は仮のものなので、画面の言語の呼び方にする
      return I18n.t("ui.guest_name") if @user.guest?

      I18n.t("ui.full_name", last: @user.last_name, first: @user.first_name).strip
    end
end
