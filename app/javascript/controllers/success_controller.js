import { Controller } from "@hotwired/stimulus"
import { playSuccess } from "../success_sound"
import { smallParty } from "../confetti"

// 達成した瞬間にだけ置かれる要素。表示されたら効果音と振動、紙ふぶきを一度だけ出す
export default class extends Controller {
  connect() {
    playSuccess()
    try { navigator.vibrate?.([40, 30, 60]) } catch (_error) { /* 振動できない端末では何もしない */ }
    // 画面がその行までスクロールし終わってから、できた場所を中心に弾けさせる（画面外なら中央寄り）
    const target = this.element.parentElement
    setTimeout(() => {
      const box = target.getBoundingClientRect()
      const visible = box.top > 0 && box.bottom < window.innerHeight
      smallParty(visible ? box.left + box.width / 2 : window.innerWidth / 2,
                 visible ? box.top + box.height / 2 : window.innerHeight / 2)
    }, 150)
    // 「戻る」で画面が復元されたときに、もう一度鳴らないようにする
    this.element.removeAttribute("data-controller")
  }
}
