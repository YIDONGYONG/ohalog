require "rails_helper"

RSpec.describe "アカウントの削除方法と、定期購入の解約", type: :request do
  around do |example|
    original = Rails.configuration.x.contact_email
    example.run
  ensure
    Rails.configuration.x.contact_email = original
  end

  it "ログインしていなくても、アプリ名と削除の方法が読める" do
    get account_deletion_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("コツログ（KotsuLog）", "アカウントを削除する", "元に戻せません", "先に Google Play で解約してください")
    expect(response.body).to include(%(href="#{PremiumPlan::MANAGE_URL}"))
  end

  it "連絡先を設定すると、ログインできない人の依頼先を出す" do
    Rails.configuration.x.contact_email = "help@example.com"
    get account_deletion_path
    expect(response.body).to include('href="mailto:help@example.com"', "アカウント削除")
  end

  it "連絡先が未設定なら、依頼先のない案内は出さない" do
    Rails.configuration.x.contact_email = nil
    get account_deletion_path
    expect(response.body).not_to include("mailto:", "ログインできないときは")
  end

  it "プライバシーポリシーから行ける" do
    get privacy_path
    expect(response.body).to include(%(href="#{account_deletion_path}"))
  end

  it "プレミアムの画面から、Google Play の解約の画面へ行ける（加入中の人も）" do
    post guest_login_path
    get premium_path
    expect(response.body).to include(%(href="#{PremiumPlan::MANAGE_URL}"), "Google Play で解約・変更する")

    User.find(session[:user_id]).update_columns(premium_until: 1.month.from_now)
    get premium_path
    expect(response.body).to include(%(href="#{PremiumPlan::MANAGE_URL}"))
  end
end
