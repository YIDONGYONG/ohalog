// この端末で通知を受け取れる状態にする。結果は "on" / "denied" / "unsupported" / "error"。
// 許可の確認はボタンを押した直後でないと出せないので、ほかの待ち時間より先に行う
export async function ensureSubscribed({ publicKey, serviceWorker, notification, send, timeoutMs = 8000 }) {
  if (!serviceWorker || !notification) return "unsupported"

  try {
    if ((await notification.requestPermission()) !== "granted") return "denied"

    // Service Worker が登録できない環境では ready がいつまでも終わらないので、待つ時間に上限を置く
    const registration = await withTimeout(serviceWorker.ready, timeoutMs)
    if (!registration.pushManager) return "unsupported"
    if (await registration.pushManager.getSubscription()) return "on"

    const subscription = await registration.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: decodeKey(publicKey) })
    const response = await send({ subscription: subscription.toJSON() })
    if (response.ok) return "on"

    await subscription.unsubscribe()
    return "error"
  } catch {
    return "error"
  }
}

function withTimeout(promise, ms) {
  let timer
  const limit = new Promise((_, reject) => { timer = setTimeout(() => reject(new Error("timeout")), ms) })
  return Promise.race([promise, limit]).finally(() => clearTimeout(timer))
}

function decodeKey(base64) {
  const padded = (base64 + "=".repeat((4 - (base64.length % 4)) % 4)).replace(/-/g, "+").replace(/_/g, "/")
  return Uint8Array.from(atob(padded), (c) => c.charCodeAt(0))
}
