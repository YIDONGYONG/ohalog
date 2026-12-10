// 達成したときの派手な演出: 色とりどりの紙ふぶきと星が、画面いっぱいに弾ける。
// 画像やライブラリは使わず、要素を作って Web Animations API で動かし、終わったら片付ける。
// 「視差効果を減らす」設定の人には出さない。
const COLORS = ["#ffd23f", "#ff7a59", "#ff5fa2", "#4fd1a1", "#4fb3ff", "#a77bff", "#ffffff"]
const STAR = "polygon(50% 0, 62% 38%, 100% 50%, 62% 62%, 50% 100%, 38% 62%, 0 50%, 38% 38%)"

const between = (min, max) => min + Math.random() * (max - min)
const pick = (list) => list[Math.floor(Math.random() * list.length)]
const reduced = () => window.matchMedia("(prefers-reduced-motion: reduce)").matches

// 演出用の透明な層。タップは下の画面に通す
function createLayer(lifetime) {
  const layer = document.createElement("div")
  layer.className = "confetti-layer"
  layer.setAttribute("aria-hidden", "true")
  layer.dataset.turboTemporary = ""
  document.body.appendChild(layer)
  setTimeout(() => layer.remove(), lifetime)
  return layer
}

function piece(layer, x, y, size) {
  const el = document.createElement("span")
  const shape = pick(["star", "circle", "strip"])
  el.style.cssText = `position:absolute;left:${x}px;top:${y}px;width:${size}px;height:${shape === "strip" ? size * 1.8 : size}px;` +
    `background:${pick(COLORS)};opacity:0;`
  if (shape === "star") el.style.clipPath = STAR
  if (shape === "circle") el.style.borderRadius = "9999px"
  layer.appendChild(el)
  return el
}

// (x, y) から四方へ弾けて、重力で落ちていく
function explode(layer, x, y, { count, power, delay = 0 }) {
  for (let i = 0; i < count; i++) {
    const angle = between(0, Math.PI * 2)
    const distance = between(power * 0.3, power)
    const dx = Math.cos(angle) * distance
    const dy = Math.sin(angle) * distance
    const spin = between(-720, 720)
    piece(layer, x, y, between(7, 18)).animate([
      { transform: "translate(0, 0) scale(0) rotate(0deg)", opacity: 1 },
      { transform: `translate(${dx}px, ${dy}px) scale(1.3) rotate(${spin / 2}deg)`, opacity: 1, offset: 0.45 },
      { transform: `translate(${dx * 1.15}px, ${dy + between(90, 220)}px) scale(0.7) rotate(${spin}deg)`, opacity: 0 }
    ], { duration: between(1100, 1900), delay, easing: "cubic-bezier(0.15, 0.7, 0.3, 1)", fill: "forwards" })
  }
}

// 画面の上から紙ふぶきが降ってくる
function rain(layer, { count, spreadMs }) {
  for (let i = 0; i < count; i++) {
    const sway = between(-80, 80)
    piece(layer, between(0, window.innerWidth), -30, between(8, 16)).animate([
      { transform: "translate(0, 0) rotate(0deg)", opacity: 1 },
      { transform: `translate(${sway}px, ${window.innerHeight * 0.55}px) rotate(${between(180, 540)}deg)`, opacity: 1, offset: 0.55 },
      { transform: `translate(${-sway}px, ${window.innerHeight + 60}px) rotate(${between(540, 900)}deg)`, opacity: 0.2 }
    ], { duration: between(2200, 3600), delay: between(0, spreadMs), easing: "linear", fill: "forwards" })
  }
}

// ひとつできた: できた場所から大きく弾けて、上からも少し降る
export function smallParty(x, y) {
  if (reduced()) return
  const layer = createLayer(4000)
  const width = window.innerWidth
  explode(layer, x, y, { count: 70, power: 220 })
  explode(layer, width * 0.15, y - 60, { count: 25, power: 120, delay: 180 })
  explode(layer, width * 0.85, y - 60, { count: 25, power: 120, delay: 320 })
  rain(layer, { count: 40, spreadMs: 500 })
}

// 全部できた: 花火のように何発も打ち上がり、紙ふぶきが降り続ける
export function bigParty() {
  if (reduced()) return
  const layer = createLayer(7000)
  const { innerWidth: width, innerHeight: height } = window
  explode(layer, width / 2, height * 0.4, { count: 130, power: 320 })
  for (let i = 1; i <= 9; i++) {
    explode(layer, between(width * 0.1, width * 0.9), between(height * 0.12, height * 0.7), { count: 55, power: 200, delay: i * 420 })
  }
  rain(layer, { count: 220, spreadMs: 3200 })
}
