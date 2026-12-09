# おすすめの習慣を「段階（ステップ）」で進められるようにする。
#   preset_key      : どのおすすめから作ったか（自分で名前をつけた習慣は null で、段階なし）
#   step            : いまの段階（1から。いきなり大きく始めず、ごく小さな一歩から）
#   step_started_on : この段階を始めた日（「何回できたか」を数える起点）
class AddStepsToCustomRoutines < ActiveRecord::Migration[8.1]
  def change
    add_column :custom_routines, :preset_key, :string
    add_column :custom_routines, :step, :integer, null: false, default: 1
    add_column :custom_routines, :step_started_on, :date
  end
end
