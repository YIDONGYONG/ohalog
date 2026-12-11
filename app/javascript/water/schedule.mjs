// 水のアラーム: 最初の時刻から1時間ごとに count 回。日付をまたぐ分は鳴らさない（サーバー側の CustomRoutine#hourly_alarm_times と同じルール）
const INTERVAL_MINUTES = 60
const MINUTES_PER_DAY = 24 * 60

const clock = (minutes) => `${Math.floor(minutes / 60)}:${String(minutes % 60).padStart(2, "0")}`

// time は "09:00" の形。読めなければ null
export function alarmRange(time, count) {
  const match = /^([01]\d|2[0-3]):([0-5]\d)/.exec(time || "")
  if (!match) return null

  const first = Number(match[1]) * 60 + Number(match[2])
  const times = Math.min(count, Math.floor((MINUTES_PER_DAY - 1 - first) / INTERVAL_MINUTES) + 1)
  return { count: times, from: clock(first), to: clock(first + (times - 1) * INTERVAL_MINUTES) }
}
