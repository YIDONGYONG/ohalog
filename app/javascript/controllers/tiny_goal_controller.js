import { Controller } from "@hotwired/stimulus"

// 質問3つの目標設定。選んだ習慣に合う「一歩の例」を出し、できあがる一文をその場で見せる。
export default class extends Controller {
  static targets = ["examples", "step", "cue", "sentence"]
  static values = { template: String }

  connect() {
    this.preview()
  }

  chooseHabit(event) {
    this.examplesTargets.forEach((group) => group.classList.toggle("hidden", group.dataset.habit !== event.target.value))
    // 前の習慣の例が残らないように、入力をいったん空にする
    this.stepTarget.value = ""
    this.preview()
  }

  useExample(event) {
    this.stepTarget.value = event.currentTarget.textContent.trim()
    this.preview()
  }

  preview() {
    const step = this.stepTarget.value.trim()
    const cue = this.cueTargets.find((input) => input.checked)
    this.sentenceTarget.classList.toggle("hidden", !step || !cue)
    if (step && cue) this.sentenceTarget.textContent = this.templateValue.replace("%cue", cue.dataset.label).replace("%step", () => step)
  }
}
