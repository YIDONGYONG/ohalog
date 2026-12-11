# 特定商取引法に基づく表記。購入する前に誰でも読めるように、ログイン不要
class SellersController < ApplicationController
  skip_before_action :require_login

  def show; end
end
