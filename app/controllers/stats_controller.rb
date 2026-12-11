# 運営者だけが見る数字。登録のメールアドレスは確認していないので、アカウントではなく専用のパスワードで守る。
# STATS_PASSWORD がなければ、ページ自体がないことにする
class StatsController < ApplicationController
  skip_before_action :require_login
  # パスワードを総当たりされないようにする
  rate_limit to: 10, within: 3.minutes
  before_action :authenticate_owner

  def show
    @metrics = ServiceMetrics.new
  end

  private

  def authenticate_owner
    password = ENV["STATS_PASSWORD"].presence
    return head :not_found unless password

    authenticate_or_request_with_http_basic("stats") do |_name, given|
      ActiveSupport::SecurityUtils.secure_compare(given, password)
    end
  end
end
