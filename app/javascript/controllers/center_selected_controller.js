import { Controller } from "@hotwired/stimulus"

// 横にスクロールする一覧を開いたとき、選んでいる項目が真ん中に来るようにする（ページの縦位置は動かさない）
export default class extends Controller {
  static targets = ["selected"]

  connect() {
    if (!this.hasSelectedTarget) return
    const list = this.element.getBoundingClientRect()
    const item = this.selectedTarget.getBoundingClientRect()
    this.element.scrollLeft += item.left - list.left - (list.width - item.width) / 2
  }
}
