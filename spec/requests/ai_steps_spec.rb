require "rails_helper"

RSpec.describe "AIで段階に分ける", type: :request do
  let!(:user) { User.create!(email: "steps@example.com", password: "password1", first_name: "山田", last_name: "太郎") }
  let(:habit) { user.custom_routines.create!(name: "ギターを弾く", icon: "star") }
  let(:steps) { (1..8).map { |i| { action: "段階#{i}をやる", minimum: "最小#{i}", minutes: i } } }
  let(:client) { instance_double(AnthropicClient, configured?: true, complete: { steps: steps }.to_json) }

  before do
    allow(AnthropicClient).to receive(:new).and_return(client)
    post login_path, params: { email: user.email, password: "password1" }
  end

  def generate = post(ai_steps_custom_routine_path(habit))

  it "8つの段階を作り、ホームの今日の習慣に反映する" do
    generate
    expect(habit.levels.reload.map(&:action_title)).to eq steps.map { |s| s[:action] }
    get root_path
    expect(response.body).to include("段階1をやる")
    get edit_custom_routine_path(habit)
    expect(response.body).to include("段階8をやる", "無料であと2回使えます")
  end

  it "AIに送るのは、習慣の名前だけ" do
    generate
    expect(client).to have_received(:complete) do |system:, user:, **|
      expect(JSON.parse(user)).to eq("habit" => "ギターを弾く")
      expect(system).not_to include("山田", "steps@example.com")
    end
  end

  it "形がおかしい返答では、何も変えず、回数も減らさない" do
    allow(client).to receive(:complete).and_return({ steps: steps.first(3) }.to_json)
    generate
    expect(habit.levels.reload).to be_empty
    expect(AiStepGenerator.new(user, client: client).remaining).to eq 3
  end

  it "長すぎる段階があれば、何も変えない" do
    broken = steps.map.with_index { |step, i| i == 2 ? step.merge(action: "あ" * 200) : step }
    allow(client).to receive(:complete).and_return({ steps: broken }.to_json)
    generate
    expect(habit.levels.reload).to be_empty
  end

  it "無料は3回まで。そのあとはプレミアムを案内する" do
    4.times { generate }
    expect(client).to have_received(:complete).exactly(3).times
    get edit_custom_routine_path(habit)
    expect(response.body).to include("プレミアムで、もっと使う")
  end

  it "失敗のくり返しは、1日の回数で止める（費用の保護）" do
    allow(client).to receive(:complete).and_return(nil)
    (AiStepGenerator::ATTEMPTS_PER_DAY + 3).times { generate }
    expect(client).to have_received(:complete).exactly(AiStepGenerator::ATTEMPTS_PER_DAY).times
  end

  it "通信の例外が起きても、使った回数に数えない" do
    allow(client).to receive(:complete).and_raise(IOError)
    expect { AiStepGenerator.new(user, client: client).call(habit) }.to raise_error(IOError)
    expect(AiStepGenerator.new(user, client: client).remaining).to eq 3
  end

  it "作っている途中の分も数えるので、同時に押しても無料の回数を超えない" do
    generator = AiStepGenerator.new(user, client: client)
    left_while_running = nil
    allow(client).to receive(:complete) do
      left_while_running = generator.remaining
      { steps: steps }.to_json
    end
    generator.call(habit)
    expect(left_while_running).to eq 2
  end

  it "プレミアムなら、4回目も使える" do
    user.update!(premium_until: 1.month.from_now)
    4.times { generate }
    expect(client).to have_received(:complete).exactly(4).times
  end

  it "ほかの人の習慣は変えられない" do
    other = User.create!(email: "o@example.com", password: "password1", first_name: "c", last_name: "d")
    theirs = other.custom_routines.create!(name: "他人の習慣", icon: "leaf")
    post ai_steps_custom_routine_path(theirs)
    expect(response).to have_http_status(:not_found)
    expect(client).not_to have_received(:complete)
  end

  it "AIの鍵がなければ、ボタンを出さない" do
    allow(client).to receive(:configured?).and_return(false)
    get edit_custom_routine_path(habit)
    expect(response.body).not_to include("AIで小さな段階に分ける")
  end
end
