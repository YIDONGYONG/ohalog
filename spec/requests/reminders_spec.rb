require "rails_helper"

RSpec.describe "朝の通知", type: :request do
  let!(:user) { User.create!(email: "rm@example.com", password: "password1", first_name: "a", last_name: "b") }

  describe "起きる時間の設定" do
    before { post login_path, params: { email: user.email, password: "password1" } }

    it "保存でき、空にすると通知なしになる" do
      patch reminder_path, params: { wake_time: "06:45" }
      expect(user.reload.wake_minutes).to eq 405
      expect(user.wake_time).to eq "06:45"
      patch reminder_path, params: { wake_time: "" }
      expect(user.reload.wake_minutes).to be_nil
    end

    it "不正な時刻は通知なし扱いにする" do
      patch reminder_path, params: { wake_time: "25:99" }
      expect(user.reload.wake_minutes).to be_nil
    end
  end

  describe "端末の登録" do
    before { post login_path, params: { email: user.email, password: "password1" } }

    let(:payload) { { subscription: { endpoint: "https://push.example/x", keys: { p256dh: "pk", auth: "au" } } } }

    it "登録でき、同じ端末を二重に作らない。解除もできる" do
      2.times { post push_subscriptions_path, params: payload, as: :json }
      expect(response).to have_http_status(:created)
      expect(user.push_subscriptions.count).to eq 1
      delete push_subscriptions_path, params: { endpoint: "https://push.example/x" }, as: :json
      expect(user.push_subscriptions.count).to eq 0
    end

    it "足りない情報では登録しない" do
      post push_subscriptions_path, params: { subscription: { endpoint: "https://push.example/y", keys: {} } }, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "定期実行の呼び出し口" do
    around do |example|
      original = ENV["REMINDER_TOKEN"]
      ENV["REMINDER_TOKEN"] = "secret-token"
      example.run
      ENV["REMINDER_TOKEN"] = original
    end

    it "合言葉が違う・なければ、存在しないふりをする" do
      post reminder_path
      expect(response).to have_http_status(:not_found)
      post reminder_path, headers: { "X-Reminder-Token" => "wrong" }
      expect(response).to have_http_status(:not_found)
    end

    it "合言葉が合えば、ログインなしで実行できる" do
      post reminder_path, headers: { "X-Reminder-Token" => "secret-token" }
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq("sent" => 0)
    end

    it "サーバー側で合言葉が未設定なら、常に拒否する" do
      ENV["REMINDER_TOKEN"] = nil
      post reminder_path, headers: { "X-Reminder-Token" => "" }
      expect(response).to have_http_status(:not_found)
    end
  end
end
