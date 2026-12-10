import { Controller } from "@hotwired/stimulus"
import { playSuccess } from "../success_sound"

// 達成した瞬間にだけ置かれる要素。表示されたら効果音と軽い振動を一度だけ出す
export default class extends Controller {
  connect() {
    playSuccess()
    try { navigator.vibrate?.([40, 30, 60]) } catch (_error) { /* 振動できない端末では何もしない */ }
    // 「戻る」で画面が復元されたときに、もう一度鳴らないようにする
    this.element.removeAttribute("data-controller")
  }
}
