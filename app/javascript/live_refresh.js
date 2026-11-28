import "@hotwired/turbo-rails"

const { StreamActions } = window.Turbo

// <turbo-stream action="live_refresh" target="live-main" data-actor-id="…" data-current-scene-id="…">
//
// Sent to everyone watching a campaign when something changes. Each browser re-fetches its own
// page (so permissions still apply per person) and swaps in the new <main> content.
// If you were looking at the current scene and the Keeper moves the table, you follow it.
StreamActions.live_refresh = function () {
  const actorId = this.getAttribute("data-actor-id")
  const currentSceneId = this.getAttribute("data-current-scene-id")
  const me = document.querySelector("meta[name='current-user-id']")?.content

  if (actorId && actorId === me) return

  const marker = document.querySelector("[data-live-scene-id]")
  if (marker && marker.dataset.liveWasCurrent === "true" && currentSceneId && currentSceneId !== marker.dataset.liveSceneId) {
    window.location.assign(`/scenes/${currentSceneId}`)
    return
  }

  scheduleRefresh()
}

let pending = false

function isEditing() {
  const active = document.activeElement
  return active && active.closest("#live-main") && ["INPUT", "TEXTAREA", "SELECT"].includes(active.tagName)
}

function scheduleRefresh() {
  if (isEditing()) {
    // Don't wipe out what someone is typing; refresh once they leave the field
    if (!pending) {
      pending = true
      document.addEventListener("focusout", () => {
        pending = false
        setTimeout(scheduleRefresh, 50)
      }, { once: true })
    }
    return
  }

  refreshMain()
}

async function refreshMain() {
  const response = await fetch(window.location.href, { headers: { Accept: "text/html" }, credentials: "same-origin" })
  if (!response.ok) return

  if (response.redirected) {
    window.location.assign(response.url)
    return
  }

  const html = await response.text()
  const next = new DOMParser().parseFromString(html, "text/html")
  const nextMain = next.getElementById("live-main")
  const main = document.getElementById("live-main")
  if (!nextMain || !main) return

  // Keep the same <details> sections open
  const openSummaries = [...main.querySelectorAll("details[open] > summary")].map((s) => s.textContent.trim())

  main.innerHTML = nextMain.innerHTML

  main.querySelectorAll("details > summary").forEach((summary) => {
    if (openSummaries.includes(summary.textContent.trim())) summary.parentElement.open = true
  })

  main.classList.add("live-flash")
  setTimeout(() => main.classList.remove("live-flash"), 900)
}
