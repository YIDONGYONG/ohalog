require "rails_helper"

RSpec.describe "ひとこと日記", type: :request do
  let!(:user) { User.create!(email: "diary@example.com", password: "password1", first_name: "a") }
  let(:habit) { user.custom_routines.create!(name: "散歩", icon: "leaf") }

  def login(who = user) = post(login_path, params: { email: who.email, password: "password1" })
  def page = Nokogiri::HTML(response.body)
  def write(body, headers: {}) = post(diary_entries_path, params: { diary_entry: { body: body } }, headers: headers)
  def turbo = { "Accept" => "text/vnd.turbo-stream.html" }

  before { login }

  describe "入力欄" do
    it "まだ何もできていない日は出ない" do
      get root_path
      expect(page.at_css("#diary_prompt form")).to be_nil
    end

    it "できたあと、ホームとルーティンの画面に出る" do
      habit.check!
      [ root_path, routines_path ].each do |path|
        get path
        prompt = page.at_css("#diary_prompt")
        expect(prompt.text).to include("今日のひとこと日記", "今日は書かない"), path
        expect(prompt.at_css("input#diary_prompt_body")["maxlength"]).to eq "100"
        expect(prompt.at_css("input#diary_prompt_body")["placeholder"]).to eq "例）外の空気が気持ちよかった"
      end
    end

    it "基本のルーティンを記録した瞬間にも出る" do
      routine = user.routines.create!(category: "meditation", current_level: 1)
      post activity_logs_path, params: { activity_log: { activity_key: routine.category } }, headers: turbo
      expect(response.body).to include('target="diary_prompt"', "今日のひとこと日記")
    end

    it "書いたら「残しました。」になり、もう聞かない" do
      habit.check!
      write "外の空気が気持ちよかった", headers: turbo
      expect(response.body).to include("残しました。")
      expect(user.diary_entries.sole).to have_attributes(body: "外の空気が気持ちよかった", written_on: Date.current)

      get root_path
      expect(page.at_css("#diary_prompt form")).to be_nil
    end

    it "「今日は書かない」はその日だけ。次の日はまた出る" do
      habit.check!
      post skip_diary_entries_path, headers: turbo
      get root_path
      expect(page.at_css("#diary_prompt form")).to be_nil

      travel 1.day do
        login
        habit.check!
        get root_path
        expect(page.at_css("#diary_prompt form")).to be_present
      end
    end

    it "1日1件。もう一度送ると上書きする" do
      write "朝"
      write "夜"
      expect(user.diary_entries.pluck(:body)).to eq [ "夜" ]
    end

    it "空白だけや、101文字は保存しない" do
      write "   ", headers: turbo
      write "あ" * 101, headers: turbo
      expect(user.diary_entries).to be_empty
      write "あ" * 100
      expect(user.diary_entries.count).to eq 1
    end
  end

  describe "思い出" do
    def entry(date, body) = user.diary_entries.create!(written_on: date, body: body)

    it "1か月前の同じ日のひとことが出る" do
      entry(Date.current - 1.month, "雨でも歩けた")
      get root_path
      expect(response.body).to include("1か月前の今日", "雨でも歩けた")
    end

    it "1年前があれば、そちらを出す" do
      entry(Date.current - 1.month, "先月のこと")
      entry(Date.current - 1.year, "去年のこと")
      get root_path
      expect(response.body).to include("1年前の今日", "去年のこと")
      expect(response.body).not_to include("先月のこと")
    end

    it "その日の記録がなければ出ない" do
      entry(Date.current - 3, "三日前")
      get root_path
      expect(response.body).not_to include("三日前", "1か月前の今日")
    end
  end

  describe "一覧・編集・削除" do
    let!(:old) { user.diary_entries.create!(written_on: Date.current - 2, body: "古いほう") }
    let!(:recent) { user.diary_entries.create!(written_on: Date.current - 1, body: "新しいほう") }

    it "プロフィールから開けて、新しい順に並ぶ" do
      get profile_path
      expect(page.at_css("a[href='#{diary_entries_path}']").text).to include("ひとこと日記")
      get diary_entries_path
      expect(page.css("article").map { |a| a.at_css("p:nth-of-type(2)").text }).to eq [ "新しいほう", "古いほう" ]
    end

    it "直せる。空にはできない" do
      patch diary_entry_path(old), params: { diary_entry: { body: "直した" } }
      expect(old.reload.body).to eq "直した"
      patch diary_entry_path(old), params: { diary_entry: { body: " " } }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(old.reload.body).to eq "直した"
    end

    it "確認してから消せる" do
      get diary_entries_path
      expect(response.body).to include('data-turbo-confirm="この日記を削除しますか？"')
      expect { delete diary_entry_path(old) }.to change(user.diary_entries, :count).by(-1)
    end

    it "ほかの人の日記は、読むことも直すことも消すこともできない" do
      other = User.create!(email: "other@example.com", password: "password1", first_name: "b")
      delete logout_path
      login(other)

      get diary_entries_path
      expect(response.body).not_to include("古いほう")
      expect(response.body).to include("まだ日記はありません。書きたい日にだけで大丈夫です。")
      get edit_diary_entry_path(old)
      expect(response).to have_http_status(:not_found)
      patch diary_entry_path(old), params: { diary_entry: { body: "のっとり" } }
      expect(response).to have_http_status(:not_found)
      delete diary_entry_path(old)
      expect(response).to have_http_status(:not_found)
      expect(old.reload.body).to eq "古いほう"
    end

    it "ログインしていないと開けない" do
      delete logout_path
      get diary_entries_path
      expect(response).to redirect_to(login_path)
    end
  end

  it "書いた文は、タグとして実行されない" do
    write "<script>alert(1)</script>"
    get diary_entries_path
    expect(response.body).not_to include("<script>alert(1)</script>")
  end

  it "英語の画面では英語" do
    habit.check!
    get root_path, headers: { "Accept-Language" => "en-US,en" }
    expect(page.at_css("#diary_prompt").text).to include("One line for today", "Not today")
  end

  it "ログには中身を残さない" do
    filtered = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters).filter("diary_entry" => { "body" => "ひみつ" })
    expect(filtered.dig("diary_entry", "body")).to eq "[FILTERED]"
  end

  # 一度開いた言語は本人の設定として保存されるので、言語ごとに分けて確かめる
  it "プライバシーポリシーに書いてある（日本語）" do
    get privacy_path
    expect(response.body).to include("入力した日記は、本人に表示するためだけに保存します。")
  end

  it "プライバシーポリシーに書いてある（英語）" do
    get privacy_path, headers: { "Accept-Language" => "en-US,en" }
    expect(response.body).to include("Diary entries are stored only so we can show them back to you.")
  end

  it "アカウントを消すと日記も消える。古いゲストの掃除でも消える" do
    write "さようなら"
    expect { user.destroy }.to change(DiaryEntry, :count).by(-1)

    guest = GuestAccount.create!
    guest.diary_entries.create!(written_on: Date.current, body: "ゲストの日記")
    GuestAccount.cleanup!(now: Time.current + GuestAccount::TTL + 1.hour)
    expect(User.where(id: guest.id)).to be_empty
    expect(DiaryEntry.count).to eq 0
  end
end
