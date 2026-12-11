# プライバシーポリシー。ストア審査・ログイン前の利用者にも見せるので、ログイン不要
class PrivacyController < ApplicationController
  skip_before_action :require_login

  def show; end
end
