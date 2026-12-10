require "rails_helper"

RSpec.describe "ホームは自分で選んだ習慣が主役", type: :request do
  let!(:user) { User.create!(email: "hh@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  def start(habit, extra = {}) = post(goal_path, params: { habit: habit }.merge(extra))
  def page = Nokogiri::HTML(response.body)
  def focus_title = page.at_css("#today_habit .habit-card-title")&.text&.strip
  def card_titles = page.css(".habit-card-title").map { |node| node.text.strip }
  def habit(key) = user.custom_routines.find_by!(preset_key: key)

  it "習慣・段階・いつやるかを選ぶと、ホームに今日の習慣が出る" do
    get new_goal_path(habit: "lib_sleep")
    expect(response.body).to include("どの段階から始めますか", "いつやりますか", "決めない", "帰宅したら")

    start("lib_sleep", step: "2", cue: "bed")
    expect(habit("lib_sleep")).to have_attributes(step: 2, cue: "bed", time_of_day: "evening")
    follow_redirect!
    expect(focus_title).to eq "いつもより30分長く寝る"
    expect(page.at_css("#today_habit").text).to include("今日の習慣", "寝る前", "ステップ 2 / 6", "Start")
    expect(response.body).not_to include("はじめての方へ")
  end

  it "いつやるかは決めなくてもよい。知らない値は無視する" do
    start("lib_sleep", cue: "bogus")
    expect(habit("lib_sleep")).to have_attributes(cue: nil, time_of_day: "anytime")
  end

  it "どの習慣も同じカードで、まだのものから順に並ぶ" do
    start("lib_sleep")
    start("lib_early_bed")
    get root_path
    expect(card_titles).to eq [ "いつもより15分長く寝る", "寝る時間のアラームを設定する" ]
    page.css("section.card:has(.habit-card-title)").each do |card|
      expect(card.text).to include("今日の習慣", "Start", "最小だけできた")
    end
  end

  it "ホームで押すとホームに戻り、Success が出る。開き直すと次の習慣になる" do
    start("lib_sleep")
    start("lib_early_bed")
    post check_custom_routine_path(habit("lib_sleep"), back_to: "home")
    expect(response).to redirect_to(root_path)
    follow_redirect!
    expect(page.at_css("#today_habit").text).to include("Success!", "あと4回できたら")
    expect(page.at_css("#today_habit").text).not_to include("次の一歩へ進む")

    get root_path
    expect(focus_title).to eq "寝る時間のアラームを設定する"
  end

  it "5回目ができたら、ホームに次の段階のボタンが出る" do
    start("lib_sleep")
    habit("lib_sleep").update_columns(step_started_on: Date.current - 4)
    4.times { |i| habit("lib_sleep").check!(Date.current - i - 1) }
    post check_custom_routine_path(habit("lib_sleep"), back_to: "home")
    follow_redirect!
    expect(page.at_css("#today_habit").text).to include("次の一歩へ進む")
  end

  it "どの習慣にも「最小だけできた」がある。押すとできたになり、あとで全部に直せる" do
    start("lib_sleep")
    get root_path
    expect(page.at_css("#today_habit").text).to include("最小だけできた", "少しだけでも大丈夫")

    post check_custom_routine_path(habit("lib_sleep"), kind: "minimum", back_to: "home")
    follow_redirect!
    expect(page.at_css("#today_habit").text).to include("Success!", "最小の行動ができました", "全部もできた")

    post check_custom_routine_path(habit("lib_sleep"), kind: "full", back_to: "home")
    expect(habit("lib_sleep").checks.sole.kind).to eq "full"
  end

  it "タイマーの習慣も「最小だけできた」で終われる" do
    start("lib_study")
    get root_path
    expect(page.at_css("#today_habit").text).to include("最小だけできた")
    get routines_path
    expect(response.body).to include("最小だけできた")
  end

  it "全部できたら、できたことを伝える" do
    start("lib_sleep")
    habit("lib_sleep").check!
    get root_path
    expect(response.body).to include("今日の習慣、できました")
  end

  it "分の段階は、ホームでタイマーになる" do
    start("lib_study", step: "2")
    get root_path
    timer = page.at_css('#today_habit [data-controller="ring-timer"]')
    expect(timer["data-ring-timer-seconds-value"]).to eq "600"
    expect(timer.at_css("form")["action"]).to eq check_custom_routine_path(habit("lib_study"), back_to: "home")
  end

  it "基本の4つも同じカードで、自分の習慣の下に並ぶ" do
    post routines_path
    start("lib_sleep")
    get root_path
    expect(card_titles.size).to eq 5
    expect(card_titles.first).to eq "いつもより15分長く寝る"
    page.css("section.card:has(.habit-card-title)").each do |card|
      expect(card.text).to include("今日の習慣", "最小だけできた")
    end

    get routines_path
    expect(card_titles.size).to eq 5
  end

  describe "基本の4つのカード" do
    before { post routines_path }

    let(:headers) { { "Accept" => "text/vnd.turbo-stream.html", "Referer" => root_url } }
    let(:exercise) { user.routines.find_by!(category: :exercise) }
    def record(kind) = post(activity_logs_path(activity_log: { activity_key: "exercise", kind: kind }), headers: headers)

    it "「最小だけできた」はできたになるが、全部には数えない。あとで全部に直せる" do
      record("minimum")
      expect(response.body).to include("Success!", "全部もできた", "back_to=home")
      expect(exercise.logs.sole).to have_attributes(achieved: true, completed_fully: false)

      record("full")
      expect(exercise.logs.sole.completed_fully).to be true
    end

    it "取り消すと、まだの状態に戻る" do
      record("minimum")
      delete undo_routine_path(exercise, back_to: "home")
      expect(response).to redirect_to(root_path)
      expect(exercise.reload).not_to be_recorded_today
      expect(exercise.logs).to be_empty
    end

    it "他の人の記録は取り消せない" do
      other = User.create!(email: "x@example.com", password: "password1", first_name: "c", last_name: "d")
      theirs = other.routines.create!(category: :reading, current_level: 1)
      delete undo_routine_path(theirs)
      expect(response).to have_http_status(:not_found)
    end
  end
end
