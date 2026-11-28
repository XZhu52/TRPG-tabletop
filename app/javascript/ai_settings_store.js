// The AI provider, model, and API key, kept only in this browser
const STORAGE_KEY = "mythosTable.ai"

export function loadAiSettings() {
  try {
    return JSON.parse(window.localStorage.getItem(STORAGE_KEY)) || {}
  } catch (_) {
    return {}
  }
}

export function saveAiSettings(settings) {
  window.localStorage.setItem(STORAGE_KEY, JSON.stringify(settings))
}

export function forgetAiSettings() {
  window.localStorage.removeItem(STORAGE_KEY)
}

export async function postWithAiKey(url, fields) {
  const settings = loadAiSettings()
  const body = new FormData()
  body.append("provider", settings.provider || "")
  body.append("model", settings.model || "")
  Object.entries(fields || {}).forEach(([key, value]) => body.append(key, value))

  const response = await fetch(url, {
    method: "POST",
    body,
    headers: { Accept: "application/json", "X-AI-Key": settings.apiKey || "" },
    credentials: "same-origin",
  }).catch(() => null)

  if (!response) return { ok: false, error: "Couldn't reach the server." }
  return response.json().catch(() => ({ ok: false, error: `Request failed (HTTP ${response.status}).` }))
}
