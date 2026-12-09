# 端末の通知の宛先を登録・解除する（JSON）
class PushSubscriptionsController < ApplicationController
  def create
    attrs = params.require(:subscription).permit(:endpoint, keys: %i[p256dh auth])
    subscription = PushSubscription.find_or_initialize_by(endpoint: attrs[:endpoint])
    # 同じ端末で別のアカウントに切り替えた場合は、宛先を今のユーザーへ付け替える
    subscription.assign_attributes(user: current_user, p256dh: attrs.dig(:keys, :p256dh), auth: attrs.dig(:keys, :auth))
    subscription.save ? head(:created) : head(:unprocessable_entity)
  end

  def destroy
    current_user.push_subscriptions.where(endpoint: params[:endpoint]).destroy_all
    head :no_content
  end
end
