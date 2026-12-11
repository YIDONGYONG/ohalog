// インターネットが切れた状態でボタンを押すと、Turbo は何も表示せずに終わる。押した人に理由を知らせる。
// （ページの移動で失敗したときは、Service Worker が案内のページを出すので、ここでは扱わない）
import { t } from "./i18n"

const SHOW_MS = 6000
const NOTICE_ID = "offline_notice"

function showNotice() {
  if (document.getElementById(NOTICE_ID)) return

  const stack = document.createElement("div")
  stack.id = NOTICE_ID
  stack.className = "toast-stack"
  stack.setAttribute("role", "alert")
  const toast = document.createElement("div")
  toast.className = "toast toast-error"
  toast.textContent = t("offline")
  stack.append(toast)
  document.body.append(stack)
  setTimeout(() => stack.remove(), SHOW_MS)
}

document.addEventListener("turbo:fetch-request-error", (event) => {
  if (event.target instanceof HTMLFormElement) showNotice()
})
