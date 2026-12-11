// 達成したときの効果音。音声ファイルは使わず、Web Audio で「キラン」と上がる4音を作る。
// ブラウザは、ユーザーが操作するまで音を出せない。タップのたびに準備しておくので、
// サーバーの返事のあと(Turbo の差し替え後)でも鳴らせる。
const NOTES = [1046.5, 1318.5, 1568, 2093] // ド・ミ・ソ・高いド
const NOTE_GAP = 0.09
const NOTE_LENGTH = 0.55
const VOLUME = 0.14

let context = null

function unlock() {
  const Context = window.AudioContext || window.webkitAudioContext
  if (!Context) return
  context ||= new Context()
  if (context.state === "suspended") context.resume()
}

document.addEventListener("click", unlock, true)
document.addEventListener("keydown", unlock, true)

export function playSuccess() {
  if (!context) return
  try {
    NOTES.forEach((frequency, index) => {
      const start = context.currentTime + index * NOTE_GAP
      const osc = context.createOscillator()
      const gain = context.createGain()
      osc.type = "triangle"
      osc.frequency.value = frequency
      gain.gain.setValueAtTime(0.0001, start)
      gain.gain.exponentialRampToValueAtTime(VOLUME, start + 0.02)
      gain.gain.exponentialRampToValueAtTime(0.0001, start + NOTE_LENGTH)
      osc.connect(gain).connect(context.destination)
      osc.start(start)
      osc.stop(start + NOTE_LENGTH)
    })
  } catch (_error) { /* 音が出なくても、記録には影響しない */ }
}
