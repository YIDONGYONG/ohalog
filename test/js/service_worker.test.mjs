import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"

// Service Worker を、ブラウザの代わりの部品の上で動かす
function load({ online = true, stored = ["old-cache"] } = {}) {
  const handlers = {}
  const saved = new Map()
  const names = new Set(stored)
  const context = {
    Request: class { constructor(url) { this.url = url } },
    Response: { error: () => "network-error" },
    fetch: async () => { if (!online) throw new TypeError("offline"); return "from-network" },
    caches: {
      open: async (name) => { names.add(name); return { add: async (request) => saved.set(request.url, "offline-page") } },
      keys: async () => [...names],
      delete: async (name) => names.delete(name),
      match: async (url) => saved.get(url)
    },
    self: {
      addEventListener: (type, handler) => { handlers[type] = handler },
      skipWaiting: async () => {},
      clients: { claim: async () => {} }
    }
  }
  vm.runInNewContext(readFileSync(new URL("../../public/service-worker.js", import.meta.url), "utf8"), context)

  const run = async (type) => { let done; handlers[type]({ waitUntil: (promise) => { done = promise } }); await done }
  const request = (mode) => { let answer; handlers.fetch({ request: { mode }, respondWith: (promise) => { answer = promise } }); return answer }
  return { run, request, saved, names }
}

test("インストールで案内のページだけを保存し、古い保存は消す", async () => {
  const worker = load()
  await worker.run("install")
  await worker.run("activate")
  assert.deepEqual([...worker.saved.keys()], ["/offline.html"])
  assert.deepEqual([...worker.names], ["ohalog-offline-v1"])
})

test("つながっていれば、いつもどおりサーバーの画面を出す", async () => {
  const worker = load()
  await worker.run("install")
  assert.equal(await worker.request("navigate"), "from-network")
})

test("つながらなければ、案内のページを出す", async () => {
  const worker = load({ online: false })
  await worker.run("install")
  assert.equal(await worker.request("navigate"), "offline-page")
})

test("ページを開く以外の通信には手を出さない", () => {
  const worker = load()
  assert.equal(worker.request("cors"), undefined)
})
