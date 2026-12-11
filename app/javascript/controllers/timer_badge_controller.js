import { Controller } from "@hotwired/stimulus"
import * as M from "../timer/timer_math.mjs"
import { timerStore } from "../timer/timer_store.js"
import { t } from "../i18n.js"

// 進行中のタイマーを、ルーティン以外の画面でも小さく見せるミニバッジ。タップでルーティン画面(そのカード)へ。
// 状態は timerStore から読むだけ。終わる瞬間には settle() を呼び、完了通知(全タブで一度だけ)を出す。
// 他の画面で終わったときは、ここから裏で記録を送る(ルーティン画面へ戻らなくても、できた分が残る)。
const ACTIVITY_LOGS_PATH = "/activity_logs"
const CUSTOM_KEY_PREFIX = "custom-" // 自分のルーティンのタイマー。送り先はそのルーティンの「できた」
const SAVED_MESSAGE_MS = 2500 // 「記録しました」を見せてから隠す時間

export default class extends Controller {
  static targets = ["label", "time"]
  static values = { routinesPath: String }

  connect() {
    this.onVisibility = () => this.sync()
    document.addEventListener("visibilitychange", this.onVisibility)
    this.unsubscribe = timerStore.subscribe(() => this.sync())
    this.sync()
  }

  disconnect() {
    clearTimeout(this.timer)
    this.unsubscribe?.()
    document.removeEventListener("visibilitychange", this.onVisibility)
  }

  sync() {
    clearTimeout(this.timer)
    const { state } = timerStore.settle()
    // ルーティン画面や、そのタイマー自体が出ている画面(ホーム)では、バッジは出さない
    if (!state || window.location.pathname.startsWith(this.routinesPathValue) ||
        document.querySelector(`[data-ring-timer-activity-key-value="${state.activityKey}"]`)) return this.hide()

    this.element.classList.remove("hidden")
    this.element.href = `${this.routinesPathValue}#${state.anchor}`
    this.labelTarget.textContent = state.label
    if (state.status === "finished") {
      this.timeTarget.textContent = t("timer_record")
      this.recordInBackground()
      return
    }
    const seconds = Math.max(Math.ceil(M.remainingMs(state, Date.now()) / 1000), 0)
    const clock = seconds < 60 ? t("seconds", { s: seconds }) : `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`
    this.timeTarget.textContent = state.status === "paused" ? t("paused_clock", { clock }) : clock
    if (state.status === "running") this.timer = setTimeout(() => this.sync(), 1000)
  }

  // 終わったタイマーを、画面を移動せずにサーバーへ送る。サーバーが開始時刻と秒数を検証する(1日1回は保証済み)。
  // 成功したら状態を片付けて短く知らせる。失敗したら「記録する」のまま残し、タップでルーティン画面から送れる
  async recordInBackground() {
    const claimed = timerStore.claimSubmit() // 別のタブがすでに送っていれば null
    if (!claimed) return
    const body = new FormData()
    body.append("activity_log[activity_key]", claimed.activityKey)
    body.append("activity_log[started_at]", claimed.startedAtIso)
    body.append("activity_log[actual_seconds]", M.actualSeconds(claimed))
    try {
      const token = document.querySelector('meta[name="csrf-token"]')?.content
      const custom = claimed.activityKey.startsWith(CUSTOM_KEY_PREFIX)
      const path = custom ? `/custom_routines/${claimed.activityKey.slice(CUSTOM_KEY_PREFIX.length)}/check` : ACTIVITY_LOGS_PATH
      const response = await fetch(path, {
        method: "POST", body, credentials: "same-origin",
        headers: { Accept: custom ? "text/html" : "text/vnd.turbo-stream.html", "X-CSRF-Token": token || "" }
      })
      if (!response.ok) return
      timerStore.clear(claimed.activityKey)
      this.element.classList.remove("hidden")
      this.timeTarget.textContent = t("timer_saved")
      this.timer = setTimeout(() => this.sync(), SAVED_MESSAGE_MS)
    } catch (_error) { /* 通信に失敗したときは、そのまま残す(あとで送れる) */ }
  }

  hide() {
    this.element.classList.add("hidden")
  }
}
