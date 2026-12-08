require "rails_helper"

RSpec.describe "月間レポート", type: :request do
  it "未ログインならログイン画面へ移動する" do
    get monthly_report_path
    expect(response).to redirect_to(login_path)
  end

  it "ゲストでも表示できる" do
    post guest_login_path
    get monthly_report_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("迎えた朝")
    expect(response.body).to include("効果を測るものではありません")
  end

  it "不正な月・未来の月を指定しても、エラーにならず表示できる" do
    post guest_login_path
    [ "abc", "2999-01", "1900-01", "" ].each do |value|
      get monthly_report_path(month: value)
      expect(response).to have_http_status(:ok)
    end
  end

  it "プロフィールからリンクされている" do
    post guest_login_path
    get profile_path
    expect(response.body).to include(monthly_report_path)
  end
end
