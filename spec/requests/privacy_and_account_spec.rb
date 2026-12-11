require "rails_helper"

RSpec.describe "プライバシーポリシー", type: :request do
  it "ログインなしで読め、取得する情報と削除方法を載せている" do
    get privacy_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("プライバシーポリシー").and include("取得する情報").and include("アカウントを削除する")
  end

  it "連絡先があるときだけ、お問い合わせの欄を出す" do
    allow(Rails.configuration.x).to receive(:contact_email).and_return(nil)
    get privacy_path
    expect(response.body).not_to include("お問い合わせ")

    allow(Rails.configuration.x).to receive(:contact_email).and_return("hello@example.com")
    get privacy_path
    expect(response.body).to include("お問い合わせ").and include("hello@example.com")
  end
end

RSpec.describe "アカウント削除", type: :request do
  let!(:user) { User.create!(email: "acct@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "未ログインなら確認画面を見られない" do
    delete logout_path
    get account_path
    expect(response).to redirect_to(login_path)
  end

  it "確認画面で、消えるものと取り消せないことを伝える" do
    get account_path
    expect(response.body).to include("元に戻せません").and include("「削除」と入力")
  end

  it "「削除」と入力しなければ消さない" do
    expect { delete account_path, params: { confirmation: "いいえ" } }.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "「削除」と入力すると、ユーザーと記録がすべて消えてログアウトされる" do
    post routines_path
    user.custom_routines.create!(name: "水を飲む", icon: "leaf", minutes: 1)
    expect { delete account_path, params: { confirmation: "削除" } }.to change(User, :count).by(-1)
      .and change(Routine, :count).by(-Routine.categories.size)
      .and change(CustomRoutine, :count).by(-1)
    expect(response).to redirect_to(root_path)

    get profile_path
    expect(response).to redirect_to(login_path)
  end
end
