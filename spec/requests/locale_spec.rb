require "rails_helper"

RSpec.describe "英語の画面", type: :request do
  JAPANESE = /[\p{Hiragana}\p{Katakana}\p{Han}]/
  ENGLISH = { "Accept-Language" => "en-US,en;q=0.9" }.freeze

  # 言語の切り替えボタンの「日本語」と、画面に出ないコメントは除いて調べる
  def japanese_left
    body = response.body.gsub(/<!--.*?-->/m, "").gsub(/<button[^>]*lang="ja"[^>]*>.*?<\/button>/m, "")
    body.lines.grep(JAPANESE).map(&:strip)
  end

  def expect_english
    expect(response).to have_http_status(:ok)
    expect(japanese_left).to eq([])
    expect(response.body).not_to include("translation missing", "translation_missing")
  end

  it "ブラウザが英語なら、ログイン前の画面を英語で出す" do
    [ root_path, login_path, new_user_path, privacy_path, account_deletion_path, seller_path ].each do |path|
      get path, headers: ENGLISH
      expect_english
    end
    expect(response.body).to include('<html lang="en">')
  end

  it "ゲストの主な画面が、すべて英語になる" do
    post guest_login_path, headers: ENGLISH
    user = User.where(guest: true).last
    expect(user.locale).to eq("en")

    paths = [ root_path, routines_path, new_goal_path, visions_path, new_vision_path, smart_goals_path,
              new_smart_goal_path, weekly_insight_path, profile_path, monthly_report_path, premium_path, new_custom_routine_path,
              new_tiny_goal_path, new_habit_plan_path, account_path ]
    paths.each do |path|
      get path, headers: ENGLISH
      expect_english
    end
    user.custom_routines.each do |routine|
      get edit_custom_routine_path(routine), headers: ENGLISH
      expect_english
    end
    CustomRoutine::STAGED_PRESETS.each_key do |key|
      get new_goal_path(habit: key), headers: ENGLISH
      follow_redirect! if response.redirect?
      expect_english
    end
  end

  it "習慣を追加して記録したあとの画面と、お知らせも英語になる" do
    post guest_login_path, headers: ENGLISH
    user = User.where(guest: true).last
    user.custom_routines.destroy_all

    post goal_path, params: { habit: "lib_water", step: 1, skip_deadline: 1 }, headers: ENGLISH
    routine = user.custom_routines.reload.last
    expect(routine.name).to eq("Drink 2L of water")
    follow_redirect!
    expect_english

    post check_custom_routine_path(routine), headers: ENGLISH
    follow_redirect!
    expect_english

    post habit_plans_path, params: { habit_plan: { title: "Read every day", weekdays: [ "1" ] } }, headers: ENGLISH
    plan = HabitPlan.last
    get habit_plan_path(plan), headers: ENGLISH
    expect_english
    post habit_plan_levels_path(plan), headers: ENGLISH
    follow_redirect!
    expect_english

    vision = user.visions.first
    get edit_vision_path(vision), headers: ENGLISH
    expect_english
    user.smart_goals.each do |goal|
      get smart_goal_path(goal), headers: ENGLISH
      expect_english
    end
  end

  it "基本のルーティンの目標も、全レベルが英語になる" do
    I18n.with_locale(:en) do
      Routine.categories.each_key do |category|
        (1..Routine::MAX_LEVEL).each do |level|
          routine = Routine.new(category: category, current_level: level)
          expect(routine.goal).not_to match(JAPANESE)
          expect(routine.category_label).not_to match(JAPANESE)
        end
      end
    end
  end

  it "切り替えボタンで選んだ言語が、ブラウザの設定より優先される" do
    patch locale_path(locale: "ja")
    get root_path, headers: ENGLISH
    expect(response.body).to include('<html lang="ja">')

    patch locale_path(locale: "en")
    get root_path
    expect(response.body).to include('<html lang="en">')
  end

  it "今日のひとことは、切り替えた言語で出す" do
    post guest_login_path, headers: ENGLISH # 名前などのサンプルも英語で作る
    patch locale_path(locale: "ja")
    get coach_path
    expect(response.body).to match(JAPANESE)

    patch locale_path(locale: "en")
    get coach_path
    expect_english
  end

  it "ホーム画面に追加するときの名前と説明も、ブラウザの言語になる" do
    get pwa_manifest_path, headers: ENGLISH
    expect(JSON.parse(response.body)).to include("name" => "KotsuLog", "lang" => "en")
    get pwa_manifest_path
    expect(JSON.parse(response.body)).to include("name" => "コツログ", "lang" => "ja")
  end

  it "知らない言語は受け付けない" do
    patch locale_path(locale: "xx")
    get root_path
    expect(response.body).to include('<html lang="ja">')
  end

  it "日本語でも英語でもないブラウザには英語を出す" do
    expect(LocaleChoice.resolve(saved: nil, accept_language: "ko-KR,ko;q=0.9")).to eq("en")
    expect(LocaleChoice.resolve(saved: nil, accept_language: "ko-KR,ja;q=0.8")).to eq("ja")
    expect(LocaleChoice.resolve(saved: nil, accept_language: nil)).to eq("ja")
  end

  it "日本語と英語の翻訳の項目がそろっている" do
    flatten = lambda do |node, prefix|
      case node
      when Hash then node.flat_map { |key, value| flatten.call(value, "#{prefix}.#{key}") }
      when Array then [ "#{prefix}[#{node.size}]" ] + node.each_with_index.flat_map { |value, i| value.is_a?(Hash) ? flatten.call(value, "#{prefix}.#{i}") : [] }
      else [ prefix ]
      end
    end
    keys = %w[ja en].index_with do |locale|
      flatten.call(YAML.load_file(Rails.root.join("config/locales/views/#{locale}.yml"))[locale], "")
    end
    # basic_routine は、日本語の定義がコード(Routine::LEVELS)にあるので英語だけに置く
    expect(keys["en"].reject { |key| key.start_with?(".basic_routine") } - keys["ja"]).to eq([])
    expect(keys["ja"] - keys["en"]).to eq([])
  end
end
