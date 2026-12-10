import { Controller } from "@hotwired/stimulus"

// 下へスクロールしたら要素を出し、いちばん上に戻ったら隠す。
// 画面が短くてスクロールできないときは、使えなくならないように最初から出す。
const REVEAL_AFTER_PX = 40

export default class extends Controller {
  connect() {
    this.update = this.update.bind(this)
    window.addEventListener("scroll", this.update, { passive: true })
    window.addEventListener("resize", this.update)
    this.update()
  }

  disconnect() {
    window.removeEventListener("scroll", this.update)
    window.removeEventListener("resize", this.update)
  }

  update() {
    const scrollable = document.documentElement.scrollHeight - window.innerHeight > REVEAL_AFTER_PX
    this.element.classList.toggle("is-visible", !scrollable || window.scrollY > REVEAL_AFTER_PX)
  }
}
