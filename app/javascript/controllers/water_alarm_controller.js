import { Controller } from "@hotwired/stimulus"
import { alarmRange } from "../water/schedule.mjs"

// 水のアラーム: 段階や最初の時刻を変えたら、「何回、何時から何時まで」の説明をその場で書き直す
export default class extends Controller {
  static targets = ["time", "summary"]
  static values = { targets: Array, step: Number, hourly: String, once: String }

  refresh() {
    const chosen = this.element.closest("form")?.querySelector("input[name=step]:checked")
    const count = this.targetsValue[Number(chosen?.value || this.stepValue) - 1]
    const range = alarmRange(this.timeTarget.value, count)
    if (!range) return

    const template = range.count === 1 ? this.onceValue : this.hourlyValue
    this.summaryTarget.textContent = template.replace("{count}", range.count).replace("{from}", range.from).replace("{to}", range.to)
  }
}
