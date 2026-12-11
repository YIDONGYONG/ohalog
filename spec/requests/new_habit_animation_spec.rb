require "rails_helper"

RSpec.describe "新しい習慣を作ったときの演出", type: :request do
  let!(:user) { User.create!(email: "born@example.com", password: "password1", first_name: "a") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  def animation = Nokogiri::HTML(response.body).at_css(".habit-born")

  it "人気の習慣を始めると、次の画面で一度だけ出る" do
    post goal_path, params: { habit: "lib_meal", step: 1 }
    follow_redirect!
    expect(animation).to be_present
    expect(animation.css(".habit-born-piece").size).to eq 6
    expect(response.body).not_to include('class="toast ">true')

    get root_path
    expect(animation).to be_nil
  end

  it "自分で作った習慣でも出る" do
    post custom_routines_path, params: { custom_routine: { name: "植物に水", icon: "leaf" } }
    follow_redirect!
    expect(animation).to be_present
  end

  it "作れなかったときは出ない" do
    post custom_routines_path, params: { custom_routine: { name: "", icon: "leaf" } }
    expect(animation).to be_nil
  end

  it "編集では出ない" do
    habit = user.custom_routines.create!(name: "本", icon: "pen")
    patch custom_routine_path(habit), params: { custom_routine: { name: "読書" } }
    follow_redirect!
    expect(animation).to be_nil
  end
end
