require "rails_helper"

RSpec.describe "プロフィール", type: :request do
  it "未ログインならログイン画面へ移動する" do
    get profile_path
    expect(response).to redirect_to(login_path)
  end

  it "ログイン中はログアウトボタンが表示される" do
    post guest_login_path
    get profile_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ログアウト")
    expect(response.body).to include("記録は約1日で消えます")
  end
end

RSpec.describe "PWA マニフェスト", type: :request do
  it "ログインなしで取得でき、ストア配信に必要な項目を含む" do
    get pwa_manifest_path
    expect(response).to have_http_status(:ok)
    json = JSON.parse(response.body)
    expect(json).to include("start_url" => "/", "display" => "standalone")
    expect(json["icons"].map { |i| i["sizes"] }).to include("192x192", "512x512")
  end
end

RSpec.describe "プロフィールのバッジ", type: :request do
  it "もらえた数と、バッジ名を表示する" do
    post guest_login_path
    get profile_path
    expect(response.body).to include("バッジ")
    expect(response.body).to include("はじめての朝")
    expect(response.body).to include("もらえました")
  end
end

RSpec.describe "ホームの朝の庭", type: :request do
  it "迎えた朝の数に応じた植物の段階を表示する" do
    post guest_login_path
    get root_path
    expect(response.body).to include("朝の庭")
    expect(response.body).to match(/若葉|花/)
    expect(response.body).to include("あと")
  end
end
