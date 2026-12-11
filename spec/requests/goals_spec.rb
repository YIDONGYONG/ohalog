require "rails_helper"

RSpec.describe "目標設定（人気の習慣）", type: :request do
  let!(:user) { User.create!(email: "goal@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  def start(habit, extra = {}) = post(goal_path, params: { habit: habit }.merge(extra))
  def routine = user.custom_routines.sole

  it "ホームの「目標設定する」から、人気の習慣の一覧が開く" do
    get root_path
    expect(response.body).to include(%(href="#{new_goal_path}"))
    get new_goal_path
    expect(response.body).to include("人気の習慣", "睡眠をしっかりとる")
  end

  it "段階の数とタイマーの分数がそろっている" do
    CustomRoutine::GOAL_PRESETS.each do |key, preset|
      expect(I18n.t("custom_routines.preset_steps.#{key}").size).to eq(preset[:minutes].size), key
    end
  end

  it "どの習慣も6段階で、忙しい日の行動がある（日本語と英語）" do
    %i[ja en].each do |locale|
      CustomRoutine::STAGED_PRESETS.each_key do |key|
        expect(I18n.t("custom_routines.preset_steps.#{key}", locale: locale).size).to eq(6), "#{locale} #{key}"
        expect(I18n.t("custom_routines.preset_backup.#{key}", locale: locale, default: "")).to be_present, "#{locale} #{key}"
      end
    end
  end

  it "分を書いた段階は、その分数のタイマーになる" do
    CustomRoutine::STAGED_PRESETS.each do |key, preset|
      I18n.t("custom_routines.preset_steps.#{key}").zip(preset[:minutes]).each do |text, minutes|
        next unless minutes

        expect(text).to include("#{minutes}分"), "#{key}: #{text}"
      end
    end
  end

  it "薬は、飲む回数を段階にしない（はじめから指示どおりに飲むもの）" do
    expect(I18n.t("custom_routines.preset_steps.lib_medicine").join).not_to match(/週\d日/)
  end

  it "選ぶと、段階と期限の入力が出る" do
    get new_goal_path(habit: "muscle_goal")
    expect(response.body).to include("スクワットを1回する", "筋トレ 30分", "目標期限", "完了", "設定しない")
  end

  it "期限を決めて始める" do
    start("muscle_goal", deadline_on: Date.current + 10)
    expect(routine).to have_attributes(name: "筋トレ", step: 1, deadline_on: Date.current + 10)
    expect(response).to redirect_to(root_path)
    follow_redirect!
    expect(response.body).to include("スクワットを1回する", "あと10日")
  end

  it "期限は決めなくてもよい" do
    start("muscle_goal", deadline_on: Date.current + 10, skip_deadline: "設定しない")
    expect(routine.deadline_on).to be_nil
  end

  it "過ぎた日は期限にできない" do
    start("muscle_goal", deadline_on: Date.current - 1)
    expect(response).to have_http_status(:unprocessable_entity)
    expect(user.custom_routines).to be_empty
  end

  it "期限が過ぎたあとも、記録や編集はできる" do
    start("muscle_goal", deadline_on: Date.current + 1)
    travel 3.days do
      post login_path, params: { email: user.email, password: "password1" }
      post check_custom_routine_path(routine)
      expect(routine.checks.count).to eq 1
      expect(routine.update(name: "水")).to be true
      get routines_path
      expect(response.body).to include("目標期限")
    end
  end

  it "水の習慣には、期限をつけない" do
    start("water_goal", deadline_on: Date.current + 10)
    expect(routine.deadline_on).to be_nil
  end

  it "同じ目標は二重に作らない。知らない習慣は一覧に戻る" do
    2.times { start("muscle_goal") }
    expect(user.custom_routines.count).to eq 1
    start("bogus")
    expect(response).to redirect_to(new_goal_path)
  end

  it "分の段階はタイマーになり、そうでない段階はボタンになる" do
    start("muscle_goal", step: "2")
    expect(routine.timer_seconds).to eq 300
    get routines_path
    expect(response.body).to include(%(data-ring-timer-activity-key-value="custom-#{routine.id}"), %(data-ring-timer-seconds-value="300"))

    routine.destroy
    start("water_goal")
    expect(routine.timer_seconds).to be_nil
    get routines_path
    expect(response.body).not_to include(%(data-ring-timer-activity-key-value="custom-#{routine.id}"))
  end

  it "タイマーが終わって送られると、今日できたになる" do
    start("stretch_goal", step: "3")
    post check_custom_routine_path(routine), params: { activity_log: { activity_key: routine.timer_key, started_at: 5.minutes.ago.iso8601, actual_seconds: 300 } }
    expect(routine.checks.sole.level_number).to eq 3
    follow_redirect!
    expect(response.body).to include("Success!", %(data-timer-clear-activity-key-value="custom-#{routine.id}"))
  end

  # 今日までの n 日分を「できた」にする（始めた日もその分さかのぼる）
  def done_days(count, kind: "full")
    routine.update_columns(step_started_on: Date.current - count)
    count.times { |i| routine.check!(Date.current - i, kind: kind) }
  end

  it "5回できるまでは次の段階を勧めない。ホームには、あと何回かを出す" do
    start("muscle_goal")
    done_days(4)
    routine.checks.where(checked_on: Date.current).delete_all
    routine.check!(Date.current - 4)
    expect(routine.steps).to have_attributes(remaining_for_next: 1, ready_for_next?: false)
    get root_path
    expect(response.body).to include("あと1回できたら")
    get routines_path
    expect(response.body).not_to include("次の一歩へ進む", "回できたら")
  end

  it "5回できたら次の段階を勧める。押すと次の段階になり、回数は数え直し" do
    start("muscle_goal")
    done_days(5)
    get routines_path
    expect(response.body).to include("次は「顔を洗ったあと、筋トレ 5分」に挑戦できます")
    expect(response.body).not_to include("回できたら、次の段階")

    patch step_custom_routine_path(routine, direction: "next", from: 1)
    expect(routine.reload.timer_seconds).to eq 300
    expect(routine.steps.remaining_for_next).to eq 5
  end

  it "「最小だけ」の日は、次の段階への回数に数えない" do
    start("muscle_goal")
    done_days(5, kind: "minimum")
    expect(routine.steps.remaining_for_next).to eq 5
  end

  it "ホームに今日やることが出る" do
    start("reading_goal")
    get root_path
    expect(response.body).to include("本を1ページ読む")
  end

  describe "人気の習慣21個" do
    it "どれも6段階で、名前は上限以内。タイマーの分数の数もそろっている" do
      expect(CustomRoutine::LIBRARY_PRESETS.size).to eq 21
      CustomRoutine::LIBRARY_PRESETS.each do |key, preset|
        expect(I18n.t("custom_routines.preset_steps.#{key}").size).to eq(6), key
        expect(preset[:minutes].size).to eq(6), key
        expect(preset[:icon]).to be_in(CustomRoutine::ICONS)
        expect(I18n.t("goals.habits.#{key}").length).to be <= CustomRoutine::NAME_MAX
      end
    end

    it "「自分で決めて作る」の画面の上に、順番どおりに並ぶ" do
      get new_custom_routine_path
      names = CustomRoutine::LIBRARY_PRESETS.keys.map { |key| I18n.t("goals.habits.#{key}") }
      list = Nokogiri::HTML(response.body).css("ol li strong").map { |node| node.text.strip }
      expect(list).to eq names
      expect(response.body.index("人気の習慣")).to be < response.body.index('id="own-habit"')
    end

    it "選ぶと、6つの段階から始める段階を選べる。はじめは1段階" do
      get new_goal_path(habit: "lib_sleep")
      radios = Nokogiri::HTML(response.body).css('input[type="radio"][name="step"]')
      expect(radios.map { |r| r["value"] }).to eq %w[1 2 3 4 5 6]
      expect(radios.select { |r| r["checked"] }.map { |r| r["value"] }).to eq %w[1]
    end

    it "選んだ段階から始める" do
      start("lib_sleep", step: "3")
      expect(routine).to have_attributes(name: "睡眠をしっかりとる", step: 3)
      expect(routine.todays_text).to eq "いつもより30分長く寝る"
    end

    it "ない段階の番号は、最初の段階にする" do
      %w[0 7 abc].each do |step|
        CustomRoutine.where(user_id: user.id).destroy_all
        start("lib_diary", step: step)
        expect(routine.step).to eq(1), step
      end
    end

    it "勉強は、選んだ段階の分数のタイマーになる" do
      start("lib_study", step: "4")
      expect(routine.timer_seconds).to eq 20 * 60
      expect(routine.todays_text).to eq "勉強 20分"
    end

    it "目標タブの人気の習慣も、段階を選んで始められる" do
      start("muscle_goal", step: "3")
      expect(routine.timer_seconds).to eq 10 * 60
    end
  end

  it "人気の5つだけを見せる。ほかの習慣は「＋」の先で全部選べる" do
    get new_goal_path
    shown = Nokogiri::HTML(response.body).css("main a strong").map { |node| node.text.strip }
    expect(shown).to eq CustomRoutine::FEATURED_LIBRARY_KEYS.map { |key| I18n.t("goals.habits.#{key}") }
    expect(response.body).not_to include("もっと見る", "自分で決めて作る", "TOP10", "筋トレ")

    get new_custom_routine_path
    CustomRoutine::LIBRARY_PRESETS.each_key { |key| expect(response.body).to include(I18n.t("goals.habits.#{key}")) }
  end

  it "「＋」は一覧のいちばん下にある。下部タブには置かない" do
    get new_goal_path
    page = Nokogiri::HTML(response.body)
    expect(page.css("main > a").last["href"]).to eq new_custom_routine_path
    expect(page.css("main > a").last["aria-label"]).to eq "ルーティンを追加"
    expect(page.at_css("a.tab-add")).to be_nil

    get routines_path
    expect(Nokogiri::HTML(response.body).at_css("a.tab-add")).to be_present
  end

  it "下部の「新しい習慣」タブから開く" do
    get routines_path
    tab = Nokogiri::HTML(response.body).css("nav.tabbar a").find { |a| a.text.strip == "新しい習慣" }
    expect(tab["href"]).to eq new_goal_path
  end

  it "上限まで作っても一覧は開ける。新しく選ぶと知らせる" do
    %w[lib_sleep lib_early_bed lib_wake].each { |key| start(key) }
    get new_goal_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("追加済み")

    # ルーティン画面には移らず、この画面で知らせる
    get new_goal_path(habit: "reading_goal")
    expect(response).to redirect_to(new_goal_path)
    follow_redirect!
    expect(response.body).to include("3つまでです")
    start("reading_goal")
    expect(response).to redirect_to(new_goal_path)
    get new_custom_routine_path
    expect(response).to redirect_to(new_goal_path)
    expect(user.custom_routines.count).to eq 3
  end
end
