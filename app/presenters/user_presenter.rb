class UserPresenter
    def initialize(user)
      @user = user
    end

    # 姓名を整形して返す
    def full_name
      I18n.t("ui.full_name", last: @user.last_name, first: @user.first_name).strip
    end
end
