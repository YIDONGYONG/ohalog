require "rails_helper"

RSpec.describe "はじめての一歩", type: :request do
  let!(:user) { User.create!(email: "first@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "ひと押しで習慣ができ、もうひと押しで最初の「できた」になる" do
    get root_path
    expect(response.body).to include("いますぐ、ひとつ始めてみる", "深呼吸を1回する", "背伸びを1回する", "本を開く")

    post tiny_goal_path, params: { tiny_goal: TinyGoal.quick_starts.first }
    habit = user.custom_routines.sole
    follow_redirect!
    expect(response.body).to include('id="today_habit"', "深呼吸を1回する")

    post check_custom_routine_path(habit, back_to: "home")
    expect(habit.checked_on?).to be true
    follow_redirect!
    expect(response.body).not_to include("いますぐ、ひとつ始めてみる")
  end

  it "英語でも、ひと押しの一歩が作れる" do
    patch locale_path(locale: "en")
    I18n.with_locale(:en) { TinyGoal.quick_starts }.each do |quick|
      expect(quick[:step].length).to be <= CustomRoutine::NAME_MAX
    end
    post tiny_goal_path, params: { tiny_goal: I18n.with_locale(:en) { TinyGoal.quick_starts.first } }
    expect(user.custom_routines.sole.name).to eq "Take one deep breath"
  end
end
