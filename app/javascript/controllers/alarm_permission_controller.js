import { Controller } from "@hotwired/stimulus"
import { ensureSubscribed } from "../push/subscribe.mjs"

// アラームを ON にして保存するとき、通知を受け取れるようにしてから送る。
// 受け取れないときは理由を見せて一度止める。もう一度押せば、そのまま保存できる（閉じ込めない）
export default class extends Controller {
  static values = { publicKey: String, denied: String, unsupported: String, error: String }
  static targets = ["toggle", "message"]

  connect() {
    this.form = this.element.closest("form")
    this.onSubmit = this.check.bind(this)
    this.form?.addEventListener("submit", this.onSubmit)
  }

  disconnect() {
    this.form?.removeEventListener("submit", this.onSubmit)
  }

  async check(event) {
    if (this.told || !this.toggleTarget.checked || event.submitter?.name === "skip_alarm") return

    // preventDefault された送信は、Turbo も送らない
    event.preventDefault()
    if (this.asking) return
    this.asking = true
    const submitter = event.submitter
    const state = await ensureSubscribed({
      publicKey: this.publicKeyValue,
      serviceWorker: navigator.serviceWorker,
      notification: "PushManager" in window ? window.Notification : null,
      send: (body) => this.register(body)
    })
    this.asking = false
    this.told = true

    if (state === "on") return this.form.requestSubmit(submitter)

    this.messageTarget.textContent = this[`${state}Value`]
    this.messageTarget.classList.remove("hidden")
    this.messageTarget.scrollIntoView({ block: "nearest" })
  }

  register(body) {
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    return fetch("/push_subscriptions", {
      method: "POST", credentials: "same-origin", body: JSON.stringify(body),
      headers: { "Content-Type": "application/json", "X-CSRF-Token": token || "" }
    })
  }
}
