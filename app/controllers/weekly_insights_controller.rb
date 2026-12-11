# 先週のふりかえり。AI の返事を待つ間に画面全体が止まらないよう、Turbo Frame で後から読み込む
class WeeklyInsightsController < ApplicationController
  def show
    @insight = WeeklyInsightWriter.new(current_user).call if current_user.premium?
  end
end
