// 画面の言語の文言。サーバーがページの最後(#js-i18n)に入れたものを使う
export function t(key, values = {}) {
  const dictionary = JSON.parse(document.getElementById("js-i18n")?.textContent || "{}")
  return String(dictionary[key] ?? key).replace(/%\{(\w+)\}/g, (_match, name) => values[name] ?? "")
}

export function duration(seconds) {
  const m = Math.floor(seconds / 60), s = seconds % 60
  if (m === 0) return t("seconds", { s })
  return s === 0 ? t("minutes", { m }) : t("minutes_seconds", { m, s })
}

export function formatDate(year, month, day) {
  return t("date", { year, month, day })
}
