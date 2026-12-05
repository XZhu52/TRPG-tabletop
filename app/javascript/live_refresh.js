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

// <turbo-stream action="token_move" data-scene-id data-member-id data-x data-y data-removed>
// Moves a token on everyone's map without reloading the page.
StreamActions.token_move = function () {
  const sceneId = this.getAttribute("data-scene-id")
  const memberId = this.getAttribute("data-member-id")
  const removed = this.getAttribute("data-removed") === "true"
  const x = this.getAttribute("data-x")
  const y = this.getAttribute("data-y")

  const board = document.querySelector(`[data-tokens-scene-id-value="${sceneId}"]`)
  if (!board) return

  const token = document.getElementById(`token_${memberId}`)
  const surface = board.querySelector("[data-tokens-target='surface']")
  const tray = board.querySelector("[data-tokens-target='tray']")

  if (!token || !surface || !tray) {
    scheduleRefresh()
    return
  }

  if (token.classList.contains("dragging")) return

  if (removed) {
    token.style.left = ""
    token.style.top = ""
    tray.appendChild(token)
  } else {
    token.style.left = `${x}%`
    token.style.top = `${y}%`
    token.dataset.left = token.style.left
    token.dataset.top = token.style.top
    if (token.parentElement !== surface) surface.appendChild(token)
  }
}

let pending = false

// The chat box is a single line we can carry across a refresh, so it never blocks one.
// Other forms (a half-written clue, a character sheet) wait until you leave them.
function isEditing() {
  const active = document.activeElement
  const typing = active && active.closest("#live-main") && !active.closest(".chat-form") && ["INPUT", "TEXTAREA", "SELECT"].includes(active.tagName)
  return typing || document.querySelector("#live-main dialog[open]") !== null
}

function scheduleRefresh() {
  if (isEditing()) {
    // Don't wipe out what someone is typing; refresh once they leave the field
    if (!pending) {
      pending = true
      const retry = () => {
        document.removeEventListener("focusout", retry)
        document.removeEventListener("close", retry, true)
        pending = false
        setTimeout(scheduleRefresh, 50)
      }
      document.addEventListener("focusout", retry)
      document.addEventListener("close", retry, true)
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

  // Keep whatever is being typed in the chat box, and the cursor in it
  const chat = main.querySelector(".chat-form input[name=body_param]")
  const chatState = chat ? { value: chat.value, focused: document.activeElement === chat, start: chat.selectionStart, end: chat.selectionEnd } : null
  const chatScroll = main.querySelector("[data-chat-target=scroll]")
  const nearBottom = chatScroll ? chatScroll.scrollHeight - chatScroll.scrollTop - chatScroll.clientHeight < 40 : true

  main.innerHTML = nextMain.innerHTML

  const newChat = main.querySelector(".chat-form input[name=body_param]")
  if (newChat && chatState) {
    newChat.value = chatState.value
    if (chatState.focused) {
      newChat.focus({ preventScroll: true })
      newChat.setSelectionRange(chatState.start, chatState.end)
    }
  }
  const newScroll = main.querySelector("[data-chat-target=scroll]")
  if (newScroll && !nearBottom && chatScroll) newScroll.scrollTop = chatScroll.scrollTop

  main.querySelectorAll("details > summary").forEach((summary) => {
    if (openSummaries.includes(summary.textContent.trim())) summary.parentElement.open = true
  })

  main.classList.add("live-flash")
  setTimeout(() => main.classList.remove("live-flash"), 900)
}
