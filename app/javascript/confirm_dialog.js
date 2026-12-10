import { Turbo } from "@hotwired/turbo-rails"

// data-turbo-confirm の確認を、アプリ内の <dialog>（shared/_confirm_dialog）で行う。
// 一部の埋め込みブラウザは window.confirm を出さずに「キャンセル」扱いにするため、標準の確認窓は使わない。
Turbo.config.forms.confirm = (message) => {
  const dialog = document.getElementById("confirm_dialog")
  if (!dialog) return Promise.resolve(window.confirm(message))

  dialog.querySelector("#confirm_dialog_message").textContent = message
  dialog.returnValue = "" // Esc で閉じたときは「キャンセル」になる
  dialog.showModal()

  return new Promise((resolve) => {
    dialog.addEventListener("close", () => resolve(dialog.returnValue === "ok"), { once: true })
  })
}
