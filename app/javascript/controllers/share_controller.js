import { Controller } from "@hotwired/stimulus"

// 個人統計の共有。端末の共有メニューを開き、使えないブラウザでは文章をコピーする。
const COPIED_LABEL_MS = 2000

export default class extends Controller {
  static values = { text: String, copied: String }

  async share() {
    try {
      if (navigator.share) return await navigator.share({ text: this.textValue })
      await navigator.clipboard.writeText(this.textValue)
      const label = this.element.getAttribute("aria-label")
      this.element.setAttribute("aria-label", this.copiedValue)
      this.element.title = this.copiedValue
      this.element.classList.add("bg-sage-tint")
      setTimeout(() => {
        this.element.setAttribute("aria-label", label)
        this.element.removeAttribute("title")
        this.element.classList.remove("bg-sage-tint")
      }, COPIED_LABEL_MS)
    } catch (_error) { /* 共有をやめたとき等は何もしない */ }
  }
}
