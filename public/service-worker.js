// 通知と、インターネットが切れたときの案内だけを受け持つ最小の Service Worker。
// アプリの画面は保存しない（古い記録を見せないため）。保存するのは案内の1ページだけ。
const OFFLINE_CACHE = "ohalog-offline-v1" // offline.html を変えたら、番号を上げる
const OFFLINE_URL = "/offline.html"

self.addEventListener("install", (event) => {
  event.waitUntil(
    caches.open(OFFLINE_CACHE)
      .then((cache) => cache.add(new Request(OFFLINE_URL, { cache: "reload" })))
      .then(() => self.skipWaiting())
  )
})

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches.keys()
      .then((names) => Promise.all(names.filter((name) => name !== OFFLINE_CACHE).map((name) => caches.delete(name))))
      .then(() => self.clients.claim())
  )
})

// ページを開く通信が失敗したときだけ、案内を返す。それ以外の通信には手を出さない
self.addEventListener("fetch", (event) => {
  if (event.request.mode !== "navigate") return

  event.respondWith(
    fetch(event.request).catch(async () => (await caches.match(OFFLINE_URL)) || Response.error())
  )
})

// サーバーからの通知（起きる時間のお知らせ）。アプリを閉じていても届く
self.addEventListener("push", (event) => {
  const data = event.data ? event.data.json() : {}
  event.waitUntil(
    self.registration.showNotification(data.title || "おはログ", {
      body: data.body || "",
      icon: "/icon-192.png",
      data: { path: data.path || "/routines" }
    })
  )
})

self.addEventListener("notificationclick", (event) => {
  event.notification.close()
  const path = event.notification.data?.path || "/routines"
  event.waitUntil(
    self.clients.matchAll({ type: "window", includeUncontrolled: true }).then((windows) => {
      for (const client of windows) {
        if ("focus" in client) {
          client.navigate?.(path)
          return client.focus()
        }
      }
      return self.clients.openWindow(path)
    })
  )
})
