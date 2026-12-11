require "rails_helper"

RSpec.describe "ホームは自分で選んだ習慣が主役", type: :request do
  let!(:user) { User.create!(email: "hh@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  def start(habit, extra = {}) = post(goal_path, params: { habit: habit }.merge(extra))
  def page = Nokogiri::HTML(response.body)
  def focus_title = page.at_css("#today_habit .routine-row-sub")&.text&.strip
  def habit(key) = user.custom_routines.find_by!(preset_key: key)

  it "習慣と段階を選ぶと、ホームに今日の習慣が出る（いつやるかは聞かない）" do
    get new_goal_path(habit: "lib_sleep")
    expect(response.body).to include("どの段階から始めますか")
    expect(response.body).not_to include("いつやりますか", "帰宅したら")

    start("lib_sleep", step: "2")
    expect(habit("lib_sleep")).to have_attributes(step: 2, cue: nil)
    follow_redirect!
    expect(focus_title).to eq "お風呂のあと、すぐ横になる"
    expect(page.at_css("#today_habit").text).to include("今日の習慣", "ステップ 2 / 6", "Start")
    expect(response.body).not_to include("はじめての方へ")
  end

  it "大きく出すのは1つだけで、残りは下に並べる" do
    start("lib_sleep")
    start("lib_early_bed")
    get root_path
    expect(page.css("#today_habit").size).to eq 1
    expect(focus_title).to eq "いつもより15分長く寝る"
    expect(page.at_css('[aria-labelledby="other-habits-title"]').text).to include("早く寝る")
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
    expect(page.at_css("#today_habit").text).to include("最小だけできた", "忙しい日は「15分だけ長く寝る」だけで大丈夫")

    post check_custom_routine_path(habit("lib_sleep"), kind: "minimum", back_to: "home")
    follow_redirect!
    expect(page.at_css("#today_habit").text).to include("Success!", "全部もできた")
    expect(page.at_css("#today_habit").text).not_to include("最小の行動ができました")

    post check_custom_routine_path(habit("lib_sleep"), kind: "full", back_to: "home")
    expect(habit("lib_sleep").checks.sole.kind).to eq "full"
  end

  it "タイマーの習慣も「最小だけできた」で終われる" do
    start("lib_study")
    get root_path
    expect(page.at_css("#today_habit").text).to include("最小だけできた")
  end

  it "全部できたら、できたことを伝える" do
    start("lib_sleep")
    habit("lib_sleep").check!
    get root_path
    expect(I18n.t("home.proverbs")).to eq %w[継続は力なり 千里の道も一歩から 塵も積もれば山となる]
    expect(I18n.t("home.proverbs").count { |proverb| response.body.include?(proverb) }).to eq 1
    expect(response.body).not_to include("今日の習慣、できました", "よくがんばりました。また明日。")
    expect(page.at_css("#today_habit")).to be_nil
  end

  it "分の段階は、ホームでタイマーになる" do
    start("lib_study", step: "2")
    get root_path
    timer = page.at_css('#today_habit [data-controller="ring-timer"]')
    expect(timer["data-ring-timer-seconds-value"]).to eq "300"
    expect(timer.at_css("form")["action"]).to eq check_custom_routine_path(habit("lib_study"), back_to: "home")
  end

  it "基本のルーティンがある人には、追加した習慣を瞑想の下に並べる" do
    post routines_path
    start("lib_sleep")
    habit("lib_sleep").check!
    get root_path
    labels = page.css("a.goal-card").map { |node| node.text.squish }
    expect(labels.last).to include("いつもより15分長く寝る", "Success!")
    expect(labels[-2]).to include(user.routines.find_by!(category: :meditation).goal)
    expect(response.body).not_to include("ほかの習慣")
  end

  it "基本のルーティンがある人は、自分の習慣の下に出る" do
    post routines_path
    start("lib_sleep")
    get root_path
    expect(response.body.index('id="today_habit"')).to be < response.body.index("今日の一歩")
  end

  it "ルーティンの行と同じ配置で、できたあとも「取り消す」は出さず、右上の × がある" do
    start("lib_sleep")
    post check_custom_routine_path(habit("lib_sleep"), back_to: "home")
    follow_redirect!
    card = page.at_css("#today_habit")
    expect(card["class"]).to include("routine-row")
    expect(card.text).not_to include("取り消す")
    form = card.at_css("form[data-turbo-confirm]")
    expect(form["action"]).to eq custom_routine_path(habit("lib_sleep"), back_to: "home")
    expect(form.at_css('input[name="_method"]')["value"]).to eq "delete"
  end

  it "ホームの × で削除すると、ホームに戻って次の習慣が出る" do
    start("lib_sleep")
    start("lib_early_bed")
    expect { delete custom_routine_path(habit("lib_sleep"), back_to: "home") }.to change { user.custom_routines.count }.by(-1)
    expect(response).to redirect_to(root_path)
    follow_redirect!
    expect(focus_title).to eq "寝る時間のアラームを設定する"
  end

  it "ルーティンの画面の行にも、今日やることと段階が出る" do
    start("lib_sleep", step: "2")
    get routines_path
    row = page.at_css("#custom_routine_#{habit('lib_sleep').id}")
    expect(row.text).to include("お風呂のあと、すぐ横になる", "ステップ 2 / 6")
  end
end
