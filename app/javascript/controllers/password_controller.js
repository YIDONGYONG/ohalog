import { Controller } from "@hotwired/stimulus"

// パスワードの表示・非表示を切り替える
export default class extends Controller {
  static targets = ["input"]

  toggle(event) {
    this.inputTarget.type = event.target.checked ? "text" : "password"
  }
}
