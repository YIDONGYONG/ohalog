import { Controller } from "@hotwired/stimulus"

// Google Play 版のアプリ(TWA)で定期購入する。購入の確認はサーバーが Google に問い合わせて行う。
const PLAY = "https://play.google.com/billing"
const PREMIUM_PATH = "/premium"

export default class extends Controller {
  static values = { failed: String }
  static targets = ["button", "playOnly", "message"]

  async connect() {
    this.service = await this.playService()
    if (!this.service && this.hasPlayOnlyTarget) {
      this.playOnlyTarget.classList.remove("hidden")
      this.buttonTargets.forEach((button) => (button.disabled = true))
    }
  }

  // ふつうのブラウザには、この仕組みがない
  async playService() {
    if (!("getDigitalGoodsService" in window)) return null
    try {
      return await window.getDigitalGoodsService(PLAY)
    } catch (_error) {
      return null
    }
  }

  async buy({ params }) {
    let response
    try {
      // 金額は Play 側の設定が使われる。total は仕様上必要なだけの値
      const request = new PaymentRequest([{ supportedMethods: PLAY, data: { sku: params.sku } }],
        { total: { label: "Total", amount: { currency: "JPY", value: "0" } } })
      response = await request.show()
    } catch (error) {
      if (error.name !== "AbortError") this.fail()
      return
    }
    const ok = await this.register(response.details.purchaseToken)
    await response.complete(ok ? "success" : "fail")
    ok ? window.location.reload() : this.fail()
  }

  // 機種変更や、購入のあとに通信が切れた場合
  async restore() {
    if (!this.service) return
    try {
      for (const purchase of await this.service.listPurchases()) {
        if (await this.register(purchase.purchaseToken)) return window.location.reload()
      }
    } catch (_error) { /* 下の案内を出す */ }
    this.fail()
  }

  // 通信できなかったときも false を返し、支払いの画面を閉じて案内を出せるようにする
  async register(purchaseToken) {
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    try {
      const response = await fetch(PREMIUM_PATH, {
        method: "POST", credentials: "same-origin", body: JSON.stringify({ purchase_token: purchaseToken }),
        headers: { "Content-Type": "application/json", "X-CSRF-Token": token || "" }
      })
      return response.ok
    } catch (_error) {
      return false
    }
  }

  fail() {
    this.messageTarget.textContent = this.failedValue
    this.messageTarget.classList.remove("hidden")
  }
}
