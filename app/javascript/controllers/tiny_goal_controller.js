import { Controller } from "@hotwired/stimulus"

// 質問3つの目標設定。選んだ習慣に合う「一歩の例」を出し、できあがる一文をその場で見せる。
export default class extends Controller {
  static targets = ["examples", "free", "step", "cue", "sentence"]
  static values = { template: String, stagedTemplate: String }

  connect() {
    this.preview()
  }

  chooseHabit(event) {
    this.examplesTargets.forEach((group) => group.classList.toggle("hidden", group.dataset.habit !== event.target.value))
    // 段階が決まっている習慣は、自分で書く欄を出さない
    this.freeTarget.classList.toggle("hidden", Boolean(this.fixedStep))
    // 前の習慣の例が残らないように、入力をいったん空にする
    this.stepTarget.value = ""
    this.preview()
  }

  useExample(event) {
    this.stepTarget.value = event.currentTarget.textContent.trim()
    this.preview()
  }

  // いま選んでいる習慣の「決まった最初の一歩」。自分で書く習慣なら undefined
  get fixedStep() {
    return this.examplesTargets.find((group) => !group.classList.contains("hidden"))?.dataset.fixedStep
  }

  preview() {
    const fixed = this.fixedStep
    const step = fixed || this.stepTarget.value.trim()
    const template = fixed ? this.stagedTemplateValue : this.templateValue
    const cue = this.cueTargets.find((input) => input.checked)
    this.sentenceTarget.classList.toggle("hidden", !step || !cue)
    if (step && cue) this.sentenceTarget.textContent = template.replace("%cue", cue.dataset.label).replace("%step", () => step)
  }
}
