require "rails_helper"

RSpec.describe "Googleでログイン", type: :request do
  let(:claims) { { "sub" => "g-123", "email" => "taro@example.com", "family_name" => "山田", "given_name" => "太郎" } }
  let(:google) { instance_double(GoogleOauth, configured?: true, claims: claims) }

  before do
    allow(GoogleOauth).to receive(:new).and_return(google)
    allow(google).to receive(:authorize_url) { |state:, **| "https://accounts.google.com/o/oauth2/v2/auth?state=#{state}" }
  end

  # 開始して、Google から同じ state で戻ってきたことにする
  def sign_in_with_google(state: nil)
    post google_session_path
    state ||= Rack::Utils.parse_query(URI(response.location).query)["state"]
    get google_callback_path(code: "abc", state: state)
  end

  def password_user(email: "taro@example.com") = User.create!(email: email, password: "password1", first_name: "a", last_name: "b")

  it "ログイン画面・登録画面にボタンがある" do
    [ login_path, new_user_path, root_path ].each do |path|
      get path
      expect(response.body).to include("Googleでログイン")
    end
  end

  it "はじめての人は、アカウントを作ってログインする" do
    expect { sign_in_with_google }.to change(User, :count).by(1)
    expect(response).to redirect_to(root_path)
    expect(User.last).to have_attributes(google_uid: "g-123", email: "taro@example.com", last_name: "山田", first_name: "太郎", guest: false)
    expect(session[:user_id]).to eq User.last.id
  end

  it "2回目からは、同じアカウントに入る" do
    sign_in_with_google
    delete logout_path
    expect { sign_in_with_google }.not_to change(User, :count)
    expect(session[:user_id]).to eq User.find_by!(google_uid: "g-123").id
  end

  it "名前が足りなくても登録できる" do
    allow(google).to receive(:claims).and_return(claims.except("family_name", "given_name").merge("name" => "Taro"))
    sign_in_with_google
    expect(User.last).to have_attributes(last_name: "Taro", first_name: "さん")
  end

  it "同じメールがパスワードで登録済みなら、勝手に入らせない" do
    existing = password_user(email: "Taro@Example.com")
    expect { sign_in_with_google }.not_to change(User, :count)
    expect(response).to redirect_to(login_path)
    expect(session[:user_id]).to be_nil
    expect(existing.reload.google_uid).to be_nil
  end

  it "パスワードでログインしてから、連携できる" do
    user = password_user
    post login_path, params: { email: user.email, password: "password1" }
    sign_in_with_google
    expect(response).to redirect_to(profile_path)
    expect(user.reload.google_uid).to eq "g-123"
  end

  it "別の人が使っている Google アカウントは連携できない" do
    password_user(email: "owner@example.com").update_columns(google_uid: "g-123")
    user = password_user
    post login_path, params: { email: user.email, password: "password1" }
    sign_in_with_google
    expect(user.reload.google_uid).to be_nil
  end

  it "ゲストがはじめて使うと、記録を引き継いだまま Google のアカウントになる" do
    post guest_login_path
    guest_id = session[:user_id]
    expect { sign_in_with_google }.not_to change(User, :count)
    expect(session[:user_id]).to eq guest_id
    expect(User.find(guest_id)).to have_attributes(google_uid: "g-123", guest: false)
  end

  it "すでに Google のアカウントがある人がゲストから使うと、そのアカウントに入る" do
    sign_in_with_google
    existing_id = session[:user_id]
    delete logout_path
    post guest_login_path
    guest_id = session[:user_id]
    sign_in_with_google
    expect(session[:user_id]).to eq existing_id
    expect(User.find(guest_id)).to be_guest
  end

  it "state が違う戻りは受け付けない" do
    expect { sign_in_with_google(state: "forged") }.not_to change(User, :count)
    expect(response).to redirect_to(login_path)
    expect(session[:user_id]).to be_nil
  end

  it "開始していないのに戻ってきても受け付けない" do
    expect { get google_callback_path(code: "abc", state: "x") }.not_to change(User, :count)
    expect(response).to redirect_to(login_path)
  end

  it "本人の確認に失敗したら、ログインしない" do
    allow(google).to receive(:claims).and_return(nil)
    expect { sign_in_with_google }.not_to change(User, :count)
    expect(response).to redirect_to(login_path)
  end

  it "鍵が未設定なら、準備中と知らせる" do
    allow(google).to receive(:configured?).and_return(false)
    post google_session_path
    expect(response).to redirect_to(login_path)
    follow_redirect!
    expect(response.body).to include("準備中")
  end
end
