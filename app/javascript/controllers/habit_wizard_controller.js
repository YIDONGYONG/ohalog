import { Controller } from "@hotwired/stimulus"
import { t, formatDate } from "../i18n.js"

// SMART の質問を1画面に1問ずつ見せる。入力は1つのフォームにまとまっていて、最後の確認画面でまとめて送る。
export default class extends Controller {
  static targets = ["step", "progress", "bar", "count", "back", "next", "skip", "titleError", "summary"]
  static values = { start: Number, empty: String, everyDay: String }

  connect() {
    this.show(this.startValue)
  }

  next() {
    if (!this.titleFilled()) return
    this.show(this.index + 1)
  }

  back() {
    this.show(this.index - 1)
  }

  // 残りの質問は答えなくてよいので、いつでも確認へ進める
  skip() {
    if (!this.titleFilled()) return
    this.show(this.lastIndex)
  }

  jump(event) {
    this.show(event.params.index)
  }

  // 入力欄の Enter は「つぎへ」。日本語入力の変換を決める Enter では進まない
  enter(event) {
    if (event.key !== "Enter" || event.isComposing || event.target.tagName !== "INPUT" || event.target.type === "submit") return
    event.preventDefault()
    if (this.index < this.lastIndex) this.next()
  }

  show(index) {
    this.index = Math.min(Math.max(index, 0), this.lastIndex)
    this.stepTargets.forEach((step, i) => step.classList.toggle("hidden", i !== this.index))
    const last = this.index === this.lastIndex
    this.progressTarget.classList.toggle("hidden", last)
    this.barTarget.style.width = `${((this.index + 1) / this.lastIndex) * 100}%`
    this.countTarget.textContent = `${this.index + 1} / ${this.lastIndex}`
    this.backTarget.classList.toggle("invisible", this.index === 0)
    this.nextTarget.classList.toggle("hidden", last)
    this.skipTarget.classList.toggle("hidden", last)
    if (last) this.fillSummary()
    window.scrollTo({ top: 0 })
  }

  get lastIndex() {
    return this.stepTargets.length - 1
  }

  // 目標名だけは必須。空なら最初の質問に戻って知らせる
  titleFilled() {
    const filled = this.element.querySelector('[name="habit_plan[title]"]').value.trim() !== ""
    this.titleErrorTarget.classList.toggle("hidden", filled)
    if (!filled && this.index !== 0) this.show(0)
    return filled
  }

  fillSummary() {
    this.summaryTargets.forEach((cell) => { cell.textContent = this.valueFor(cell.dataset.field) || this.emptyValue })
  }

  valueFor(field) {
    if (field === "weekdays") {
      const all = [...this.element.querySelectorAll('input[type="checkbox"][name="habit_plan[weekdays][]"]')]
      const checked = all.filter((input) => input.checked)
      return checked.length === all.length ? this.everyDayValue : checked.map((input) => input.dataset.label).join(t("list_separator"))
    }
    const inputs = [...this.element.querySelectorAll(`[name="habit_plan[${field}]"]`)]
    if (inputs[0]?.type === "radio") return inputs.find((input) => input.checked)?.dataset.label
    const value = inputs[0]?.value.trim()
    if (inputs[0]?.type !== "date" || !value) return value
    const [year, month, day] = value.split("-").map(Number)
    return formatDate(year, month, day)
  }
}
