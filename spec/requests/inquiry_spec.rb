require "rails_helper"

RSpec.describe "お問い合わせ", type: :request do
  let!(:user) { User.create!(email: "ask@example.com", password: "password1", first_name: "a") }

  before do
    ActionMailer::Base.deliveries.clear
    post login_path, params: { email: user.email, password: "password1" }
  end

  it "プロフィールから開ける" do
    get profile_path
    expect(response.body).to include(%(href="#{new_inquiry_path}"), "お問い合わせ")
  end

  it "送ると運営者に届き、返信先は本人になる" do
    post inquiry_path, params: { body: "アラームが鳴りません" }
    expect(response).to redirect_to(profile_path)
    mail = ActionMailer::Base.deliveries.sole
    expect(mail.to).to eq [ "dlehddyd535@gmail.com" ]
    expect(mail.reply_to).to eq [ "ask@example.com" ]
    expect(mail.body.decoded).to include("アラームが鳴りません")
    follow_redirect!
    expect(response.body).to include("送りました。ありがとうございます。")
  end

  it "空では送らない" do
    post inquiry_path, params: { body: "  " }
    expect(ActionMailer::Base.deliveries).to be_empty
  end

  it "メールの設定がないときは、送ったと言わず、アドレスを案内して内容を残す" do
    allow(Rails.configuration.x).to receive(:mail_enabled).and_return(false)
    post inquiry_path, params: { body: "こんにちは" }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.body).to include("送れませんでした。dlehddyd535@gmail.com へメールしてください。", "こんにちは")
  end

  it "送信に失敗しても、エラー画面にしない" do
    allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_now).and_raise(Net::OpenTimeout)
    post inquiry_path, params: { body: "こんにちは" }
    expect(response.body).to include("送れませんでした")
  end

  it "ゲストには、フォームの代わりにメールアドレスを見せる" do
    delete logout_path
    post guest_login_path
    get new_inquiry_path
    expect(response.body).to include("mailto:dlehddyd535@gmail.com")
    expect(response.body).not_to include("<textarea")
  end
end
