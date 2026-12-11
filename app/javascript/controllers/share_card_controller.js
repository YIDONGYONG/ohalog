import { Controller } from "@hotwired/stimulus"

// 「できた！」の画像を端末の中で描いて、共有メニューを開く。画像を共有できない端末では保存する。
const SIZE = 1080
const FILE_NAME = "kotsulog.png"
const REVOKE_AFTER_MS = 10000 // すぐに消すと、保存が始まる前に失敗するブラウザがある
const FONT = '"Hiragino Sans", "Noto Sans JP", system-ui, sans-serif'
const COLORS = { top: "#dcefe3", bottom: "#f4f6ee", sun: "#f3c77a", ink: "#1f3d31", brand: "#2f5d4c", card: "#ffffff" }

export default class extends Controller {
  static values = { number: Number, headline: String, unit: String, tagline: String, brand: String, text: String }
  static targets = ["saved"]

  async share() {
    const blob = await this.draw()
    const file = new File([blob], FILE_NAME, { type: "image/png" })
    try {
      if (navigator.canShare?.({ files: [file] })) return await navigator.share({ files: [file], text: this.textValue })
      this.save(blob)
    } catch (error) {
      // 本人が共有をやめたときは何もしない。それ以外の失敗は、画像の保存に切り替える
      if (error.name !== "AbortError") this.save(blob)
    }
  }

  save(blob) {
    const link = document.createElement("a")
    link.href = URL.createObjectURL(blob)
    link.download = FILE_NAME
    link.click()
    setTimeout(() => URL.revokeObjectURL(link.href), REVOKE_AFTER_MS)
    this.savedTarget.classList.remove("hidden")
  }

  draw() {
    const canvas = document.createElement("canvas")
    canvas.width = canvas.height = SIZE
    const context = canvas.getContext("2d")

    const background = context.createLinearGradient(0, 0, 0, SIZE)
    background.addColorStop(0, COLORS.top)
    background.addColorStop(1, COLORS.bottom)
    context.fillStyle = background
    context.fillRect(0, 0, SIZE, SIZE)

    context.fillStyle = COLORS.card
    context.beginPath()
    context.roundRect(80, 80, SIZE - 160, SIZE - 160, 64)
    context.fill()

    context.fillStyle = COLORS.sun
    context.beginPath()
    context.arc(SIZE / 2, 260, 90, 0, Math.PI * 2)
    context.fill()

    context.textAlign = "center"
    this.write(context, String(this.numberValue), 600, 260, COLORS.brand)
    this.write(context, this.unitValue, 680, 52, COLORS.brand)
    this.write(context, this.headlineValue, 800, 56, COLORS.ink)
    this.write(context, this.taglineValue, 875, 36, COLORS.ink, "normal")
    this.write(context, this.brandValue, 955, 34, COLORS.brand)

    return new Promise((resolve) => canvas.toBlob(resolve, "image/png"))
  }

  // 長い文は、横幅に収まるように縮める
  write(context, text, y, size, color, weight = "bold") {
    context.fillStyle = color
    context.font = `${weight} ${size}px ${FONT}`
    context.fillText(text, SIZE / 2, y, SIZE - 240)
  }
}
