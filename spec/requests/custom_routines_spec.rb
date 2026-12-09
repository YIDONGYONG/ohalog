require "rails_helper"

RSpec.describe "自分のルーティン", type: :request do
  before { post guest_login_path }

  let(:user) { User.order(:created_at).last }
  let(:valid) { { custom_routine: { name: "水を飲む", icon: "water", minutes: 1 } } }

  it "未ログインならログイン画面へ移動する" do
    delete logout_path
    get new_custom_routine_path
    expect(response).to redirect_to(login_path)
  end

  it "作成するとルーティン画面に表示される" do
    expect { post custom_routines_path, params: valid }.to change { user.custom_routines.count }.by(1)
    follow_redirect!
    expect(response.body).to include("追加しました")
    expect(response.body).to include("水を飲む")
    expect(response.body).not_to include("{checked")
    expect(response.body).to include("できた")
    expect(response.body).to include("自分のルーティン")
  end

  it "入力が不正なら保存せずエラーを表示する" do
    expect { post custom_routines_path, params: { custom_routine: { name: "", icon: "water" } } }
      .not_to change(CustomRoutine, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("名前")
  end

  it "上限を超えては作れない" do
    CustomRoutine::MAX_PER_USER.times { post custom_routines_path, params: valid }
    expect { post custom_routines_path, params: valid }.not_to change(CustomRoutine, :count)
    get routines_path
    expect(response.body).to include("つまでです")
    expect(response.body).not_to include("＋ 自分のルーティンを追加")
  end

  it "更新と削除ができる" do
    post custom_routines_path, params: valid
    routine = user.custom_routines.last
    patch custom_routine_path(routine), params: { custom_routine: { name: "散歩" } }
    expect(routine.reload.name).to eq("散歩")
    expect { delete custom_routine_path(routine) }.to change(CustomRoutine, :count).by(-1)
  end

  it "チェックと取り消しができる" do
    post custom_routines_path, params: valid
    routine = user.custom_routines.last
    post check_custom_routine_path(routine)
    expect(routine).to be_checked_on
    get routines_path
    expect(response.body).to include("今日できました")
    delete uncheck_custom_routine_path(routine)
    expect(routine).not_to be_checked_on
  end

  it "他のユーザーのルーティンは触れない" do
    other = User.create!(email: "o@example.com", password: "password1", first_name: "a", last_name: "b")
    routine = other.custom_routines.create!(name: "他人の", icon: "leaf")
    patch custom_routine_path(routine), params: { custom_routine: { name: "乗っ取り" } }
    expect(response).to have_http_status(:not_found)
    expect(routine.reload.name).to eq("他人の")
    expect { delete custom_routine_path(routine) }.not_to change(CustomRoutine, :count)
    post check_custom_routine_path(routine)
    expect(routine.checks.count).to eq(0)
  end

  it "月間レポートに、自分のルーティンの日数を別枠で表示する" do
    post custom_routines_path, params: valid
    post check_custom_routine_path(user.custom_routines.last)
    get monthly_report_path
    expect(response.body).to include("自分のルーティン")
    expect(response.body).to include("水を飲む")
  end
end

RSpec.describe "自分のルーティンのやる曜日", type: :request do
  let!(:user) { User.create!(email: "wd2@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "曜日を指定して作れる" do
    post custom_routines_path, params: { custom_routine: { name: "筋トレ", icon: "walk", weekdays: [ "", "1", "4" ] } }
    expect(user.custom_routines.last.weekdays).to eq [ 1, 4 ]
  end

  it "やらない曜日は、チェックの代わりに「お休みの日」と表示する" do
    travel_to Time.zone.local(2026, 12, 8, 9) do # 火曜
      user.custom_routines.create!(name: "筋トレ", icon: "walk", weekdays: [ 1 ])
      get routines_path
      expect(response.body).to include("今日はお休みの日です").and include("月")
    end
  end
end

RSpec.describe "自分のルーティンの並べ替え", type: :request do
  let!(:user) { User.create!(email: "mv@example.com", password: "password1", first_name: "a", last_name: "b") }
  let!(:a) { user.custom_routines.create!(name: "A", icon: "leaf") }
  let!(:b) { user.custom_routines.create!(name: "B", icon: "leaf") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "下へ動かすと順番が入れ替わる" do
    patch move_custom_routine_path(a, direction: "down")
    expect(response).to have_http_status(:see_other)
    expect(user.custom_routines.in_order.map(&:name)).to eq %w[B A]
  end

  it "up / down 以外の値や、他人のルーティンは動かせない" do
    patch move_custom_routine_path(a, direction: "sideways")
    expect(user.custom_routines.in_order.map(&:name)).to eq %w[A B]

    other = User.create!(email: "ot@example.com", password: "password1", first_name: "c", last_name: "d")
    theirs = other.custom_routines.create!(name: "Z", icon: "leaf")
    patch move_custom_routine_path(theirs, direction: "up")
    expect(response).to have_http_status(:not_found)
  end

  it "時間帯を指定して作れる" do
    post custom_routines_path, params: { custom_routine: { name: "夜の読書", icon: "pen", time_of_day: "evening", weekdays: [ "0" ] } }
    expect(user.custom_routines.find_by(name: "夜の読書").time_of_day).to eq "evening"
  end
end

RSpec.describe "自分のルーティンのおすすめ", type: :request do
  let!(:user) { User.create!(email: "ps@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "作成画面におすすめの一覧を表示する" do
    get new_custom_routine_path
    expect(response.body).to include("おすすめから選ぶ").and include("水を1杯飲む").and include("朝の散歩")
  end

  it "おすすめを選ぶと、名前・目安の時間・時間帯が入った状態で開く" do
    get new_custom_routine_path(preset: "walk")
    expect(response.body).to include('value="朝の散歩"').and include('value="15"')
    expect(response.body).to match(/checked="checked"[^>]*value="morning"|value="morning"[^>]*checked="checked"/)
  end

  it "知らないおすすめのキーは無視して、空の作成画面を開く" do
    get new_custom_routine_path(preset: "nope")
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include('value="朝の散歩"')
  end

  it "全おすすめが、そのまま保存できる内容になっている" do
    CustomRoutine::PRESETS.each_key do |key|
      routine = user.custom_routines.build(CustomRoutine::PRESETS[key].merge(name: I18n.t("custom_routines.presets.#{key}")))
      expect(routine).to be_valid, "#{key}: #{routine.errors.full_messages}"
    end
  end
end
