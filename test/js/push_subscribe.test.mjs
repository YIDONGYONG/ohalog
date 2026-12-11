import { test } from "node:test"
import assert from "node:assert/strict"
import { ensureSubscribed } from "../../app/javascript/push/subscribe.mjs"

// ブラウザの代わりの偽物。必要なところだけ差し替える
function fake({ permission = "granted", existing = null, ok = true, ready } = {}) {
  const calls = { sent: 0, unsubscribed: 0 }
  const subscription = { toJSON: () => ({}), unsubscribe: async () => { calls.unsubscribed++ } }
  const registration = { pushManager: { getSubscription: async () => existing, subscribe: async () => subscription } }
  return {
    calls,
    options: {
      publicKey: "AAAA",
      serviceWorker: { ready: ready || Promise.resolve(registration) },
      notification: { requestPermission: async () => permission },
      send: async () => { calls.sent++; return { ok } },
      timeoutMs: 20
    }
  }
}

test("許可されたら、端末を登録して on", async () => {
  const { options, calls } = fake()
  assert.equal(await ensureSubscribed(options), "on")
  assert.equal(calls.sent, 1)
})

test("登録済みなら、そのまま on", async () => {
  const { options, calls } = fake({ existing: {} })
  assert.equal(await ensureSubscribed(options), "on")
  assert.equal(calls.sent, 0)
})

test("断られたら denied", async () => {
  assert.equal(await ensureSubscribed(fake({ permission: "denied" }).options), "denied")
})

test("通知がない端末は unsupported", async () => {
  assert.equal(await ensureSubscribed({ ...fake().options, notification: null }), "unsupported")
})

test("サーバーに登録できなければ error。端末側の登録も戻す", async () => {
  const { options, calls } = fake({ ok: false })
  assert.equal(await ensureSubscribed(options), "error")
  assert.equal(calls.unsubscribed, 1)
})

test("Service Worker が返ってこなくても、待ち続けない", async () => {
  assert.equal(await ensureSubscribed(fake({ ready: new Promise(() => {}) }).options), "error")
})
