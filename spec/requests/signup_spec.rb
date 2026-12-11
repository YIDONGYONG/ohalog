require "rails_helper"

RSpec.describe "かんたんな登録", type: :request do
  it "入力は、呼び名・メール・パスワードの3つ" do
    get new_user_path
    expect(response.body).to include("ニックネーム", 'name="user[email]"', 'name="user[password]"', "パスワードを表示する")
    expect(response.body).not_to include('name="user[last_name]"', 'name="user[password_confirmation]"')

    expect { post users_path, params: { user: { first_name: "はな", email: "h@example.com", password: "password1" } } }.to change(User, :count).by(1)
    follow_redirect!
    expect(response.body).to include("はな")
  end

  it "ゲストの見本の名前やメールは、登録の欄に入れない" do
    post guest_login_path
    get new_user_path
    expect(response.body).not_to include("@guest.ohalog.invalid", 'value="ユーザー"')
    expect(response.body).to include("そのまま使えます")
  end

  it "英語の「1日」は単数で書く" do
    expect(I18n.t("share_card.total", count: 1, locale: :en)).to eq("1 day done so far!")
    expect(I18n.t("share_card.total", count: 2, locale: :en)).to eq("2 days done so far!")
    expect(I18n.t("share_card.unit", count: 1, locale: :en)).to eq("day")
  end
end
