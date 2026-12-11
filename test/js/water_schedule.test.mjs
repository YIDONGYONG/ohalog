import { test } from "node:test"
import assert from "node:assert/strict"
import { alarmRange } from "../../app/javascript/water/schedule.mjs"

test("8杯なら、9時から1時間ごとに8回（16時まで）", () => {
  assert.deepEqual(alarmRange("09:00", 8), { count: 8, from: "9:00", to: "16:00" })
})

test("1杯なら1回", () => {
  assert.deepEqual(alarmRange("07:30", 1), { count: 1, from: "7:30", to: "7:30" })
})

test("日付をまたぐ分は鳴らさない", () => {
  assert.deepEqual(alarmRange("20:00", 8), { count: 4, from: "20:00", to: "23:00" })
})

test("時刻が空なら何もしない", () => {
  assert.equal(alarmRange("", 8), null)
})
