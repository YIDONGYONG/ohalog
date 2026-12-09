import { Controller } from "@hotwired/stimulus"

// 朝の通知のオン/オフ。ブラウザの許可を求めて、端末の宛先をサーバーへ登録する。
const SUBSCRIPTIONS_PATH = "/push_subscriptions"

export default class extends Controller {
  static values = { publicKey: String }
  static targets = ["button", "status"]

  async connect() {
    if (!("serviceWorker" in navigator) || !("PushManager" in window)) {
      this.show("unsupported")
      return
    }
    const registration = await navigator.serviceWorker.ready
    this.show((await registration.pushManager.getSubscription()) ? "on" : "off")
  }

  async toggle() {
    const registration = await navigator.serviceWorker.ready
    const existing = await registration.pushManager.getSubscription()
    if (existing) return this.disable(existing)
    return this.enable(registration)
  }

  async enable(registration) {
    if ((await Notification.requestPermission()) !== "granted") return this.show("denied")
    const subscription = await registration.pushManager.subscribe({
      userVisibleOnly: true, applicationServerKey: this.decodeKey(this.publicKeyValue)
    })
    const response = await this.send("POST", { subscription: subscription.toJSON() })
    if (!response.ok) { await subscription.unsubscribe(); return this.show("error") }
    this.show("on")
  }

  async disable(subscription) {
    await this.send("DELETE", { endpoint: subscription.endpoint })
    await subscription.unsubscribe()
    this.show("off")
  }

  send(method, body) {
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    return fetch(SUBSCRIPTIONS_PATH, {
      method, credentials: "same-origin", body: JSON.stringify(body),
      headers: { "Content-Type": "application/json", "X-CSRF-Token": token || "" }
    })
  }

  // 表示する文言は、サーバー側（locale）が data-* で持っている
  show(state) {
    this.statusTarget.textContent = this.element.dataset[`push${state[0].toUpperCase()}${state.slice(1)}`]
    this.buttonTarget.textContent = this.element.dataset[state === "on" ? "pushDisableLabel" : "pushEnableLabel"]
    this.buttonTarget.disabled = state === "unsupported" || state === "denied"
  }

  decodeKey(base64) {
    const padded = (base64 + "=".repeat((4 - (base64.length % 4)) % 4)).replace(/-/g, "+").replace(/_/g, "/")
    return Uint8Array.from(atob(padded), (c) => c.charCodeAt(0))
  }
}
