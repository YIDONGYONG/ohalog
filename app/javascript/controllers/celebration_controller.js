import { Controller } from "@hotwired/stimulus"
import { bigParty } from "../confetti"
import { playSuccess } from "../success_sound"

// 全部達成のお祝い。花火と紙ふぶきを出して、数秒後(またはタップ)で片付ける。
export default class extends Controller {
  static values = { delay: { type: Number, default: 6000 } }

  connect() {
    try { navigator.vibrate?.([100, 50, 100, 50, 250]) } catch (_error) { /* 振動できない端末では何もしない */ }
    playSuccess()
    this.encore = setTimeout(() => playSuccess(), 900)
    bigParty()
    this.timer = setTimeout(() => this.close(), this.delayValue)
  }

  disconnect() {
    clearTimeout(this.timer)
    clearTimeout(this.encore)
  }

  close(event) {
    // 中のリンクを押したときは、先に移動させてから片付ける（先に消すと、移動しなくなる）
    if (event?.target.closest("a")) return setTimeout(() => this.close(), 0)
    document.querySelectorAll(".confetti-layer").forEach((layer) => layer.remove())
    this.element.remove()
  }
}
