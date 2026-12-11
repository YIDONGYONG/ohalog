require "rails_helper"

RSpec.describe "問い合わせ先と、オフラインの案内", type: :request do
  it "問い合わせ先が、プライバシーポリシーと削除の案内に出る" do
    expect(Rails.configuration.x.contact_email).to be_present
    [ privacy_path, account_deletion_path ].each do |path|
      get path
      expect(response.body).to include("mailto:#{Rails.configuration.x.contact_email}")
    end
  end

  it "ボタンが押せなかったときの文を、画面の言語で渡す" do
    get root_path
    expect(response.body).to include("インターネットにつながっていません。")
    get root_path, headers: { "Accept-Language" => "en" }
    expect(response.body).to include("Try again once you")
  end
end
