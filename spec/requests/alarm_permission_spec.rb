require "rails_helper"

RSpec.describe "アラームの通知の許可", type: :request do
  let!(:user) { User.create!(email: "perm@example.com", password: "password1", first_name: "a") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  def page = Nokogiri::HTML(response.body)

  it "通知を送れる環境では、保存するときに許可をもらう仕組みがつく" do
    allow(PushSender).to receive_messages(configured?: true, public_key: "AAAA")
    get new_goal_path(habit: "lib_meal")
    wrapper = page.at_css('form [data-controller="alarm-permission"]')
    expect(wrapper["data-alarm-permission-denied-value"]).to include("ブロックされています")
    expect(wrapper.at_css('input#alarm_on[data-alarm-permission-target="toggle"]')).to be_present
    expect(wrapper.at_css('[data-alarm-permission-target="message"][role="alert"]')).to be_present
  end

  it "通知を送れない環境では、何もつけない" do
    allow(PushSender).to receive(:configured?).and_return(false)
    get new_goal_path(habit: "lib_meal")
    expect(page.at_css('[data-controller="alarm-permission"]')).to be_nil
  end

  # YAML は on / off というキーを true / false と読むので、引用符がないと翻訳が見つからず画面が壊れる
  it "通知の状態の文言が、日本語でも英語でも正しく入る" do
    allow(PushSender).to receive_messages(configured?: true, public_key: "AAAA")
    [ "ja", "en-US,en" ].each do |language|
      get new_goal_path(habit: "lib_meal"), headers: { "Accept-Language" => language }
      expect(response.body).not_to include("translation_missing", "translation missing")
      box = page.at_css('[data-controller="push"]')
      expect(box["data-push-on"]).to be_present
      expect(box["data-push-off"]).to be_present
    end
  end

  it "翻訳ファイルに、true / false と読まれてしまうキーがない" do
    boolean_keys = ->(node) { node.is_a?(Hash) ? node.keys.grep_v(String).grep_v(Symbol) + node.values.flat_map { |v| boolean_keys.(v) } : [] }
    Dir[Rails.root.join("config/locales/**/*.yml")].each do |file|
      expect(boolean_keys.(YAML.load_file(file))).to eq([]), file
    end
  end
end
