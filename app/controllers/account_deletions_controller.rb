# アカウントの削除方法の案内。Google Play は、アプリを入れ直さなくても削除を頼めるページを求めるので、ログイン不要
class AccountDeletionsController < ApplicationController
  skip_before_action :require_login

  def show; end
end
