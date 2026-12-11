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
  it "習慣ごとのバッジだけを表示し、月間チャレンジと星のバッジは出さない" do
    post guest_login_path
    get profile_path
    expect(response.body).to include("習慣ごとのバッジ")
    expect(response.body).not_to include("月間チャレンジ", "はじめての朝", "休んでも、もらったバッジは消えません")
  end
end
