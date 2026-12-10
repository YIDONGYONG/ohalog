require "rails_helper"

RSpec.describe SmartGoals::TemplateGenerator do
  let(:user) { User.create!(email: "tg@example.com", password: "password1", first_name: "a", last_name: "b") }

  def plan_for(title, attributes = {})
    form = HabitPlanForm.new({ title: title }.merge(attributes))
    expect(form.save(user)).to be true
    form.plan
  end

  def generate(title, attributes = {}) = described_class.new(plan_for(title, attributes))

  it "番号が1〜8の8段階を作り、どれも行動と最小の行動を持つ" do
    levels = generate("読書を習慣にする").call
    expect(levels.map { |level| level[:level_number] }).to eq (1..8).to_a
    expect(levels.map { |level| level.values_at(:action_title, :minimum_action, :completion_condition) }.flatten).to all(be_present)
  end

  it "8段階目は、本人が書いた目標そのもの" do
    final = generate("読書を習慣にする", behavior: "寝る前に本を読む", measure: "10ページ", minimum_action: "1文読む", daily_minutes: "20").call.last
    expect(final).to include(action_title: "寝る前に本を読む", completion_condition: "10ページ", minimum_action: "1文読む", estimated_minutes: 20)
  end

  it "最小の行動を書いていなければ、8段階目の忙しい日は7段階目と同じ" do
    levels = generate("読書を習慣にする").call
    expect(levels.last[:minimum_action]).to eq levels[6][:minimum_action]
  end

  it "習慣の種類で、段階の内容が変わる" do
    { "毎朝の運動" => "exercise", "読書を続ける" => "reading", "朝のお祈り" => "prayer", "瞑想する" => "meditation",
      "英語の勉強" => "study", "日記をつける" => "writing", "早起き" => "other" }.each do |title, type|
      user.custom_routines.destroy_all
      generator = generate(title)
      expect(generator.type).to eq(type), title
      expect(generator.call.size).to eq 8
    end
  end

  it "どの段階も、本人が使える時間より長くしない" do
    expect(generate("運動する", daily_minutes: "5").call.map { |level| level[:estimated_minutes] }.max).to eq 5
  end

  it "長い目標名でも、そのまま保存できる" do
    plan = plan_for("あ" * CustomRoutine::NAME_MAX, behavior: "い" * HabitPlan::TEXT_MAX, minimum_action: "う" * HabitPlan::TEXT_MAX)
    expect(plan.custom_routine.levels.count).to eq 8
  end
end
