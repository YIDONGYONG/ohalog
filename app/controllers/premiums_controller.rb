# プレミアム（有料プラン）の案内と、Google Play で購入した結果の受け取り
class PremiumsController < ApplicationController
  STATUSES = { ok: :created, invalid: :unprocessable_entity, taken: :conflict }.freeze
  # 受け付けるたびに Google へ問い合わせるので、くり返し送れないようにする
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { head :too_many_requests }

  def show; end

  # 端末が購入したあとに呼ぶ（JSON）。Google に確かめられた場合だけ、プレミアムにする
  def create
    return head :not_found unless GooglePlayBilling.configured?
    # ゲストの記録は約1日で消えるので、購入させない
    return head :forbidden if current_user.guest?

    head STATUSES.fetch(PremiumSubscription.new(current_user).apply(params[:purchase_token].to_s))
  end
end
