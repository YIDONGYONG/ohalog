# ホームの「今日のひとこと」。遅い処理（AI）で画面全体を待たせないよう、Turbo Frame で後から読み込む
class CoachesController < ApplicationController
  def show
    @message = MorningCoach.new.message_for(current_user)
  end
end
