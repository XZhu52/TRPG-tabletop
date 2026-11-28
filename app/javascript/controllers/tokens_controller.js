import { Controller } from "@hotwired/stimulus"

// Drag investigator tokens around the scene map.
// Drop inside the map to place/move a token; drop outside to take it back off the map.
// Other people's screens are updated by the "token_move" stream action (see live_refresh.js).
export default class extends Controller {
  static targets = ["surface", "tray", "token"]
  static values = { sceneId: Number, url: String }

  tokenTargetConnected(token) {
    if (token.dataset.draggable !== "true") return
    token.addEventListener("pointerdown", this.start)
  }

  tokenTargetDisconnected(token) {
    token.removeEventListener("pointerdown", this.start)
  }

  start = (event) => {
    if (event.button !== 0) return
    event.preventDefault()
    event.stopPropagation()

    const token = event.currentTarget
    const startX = event.clientX
    const startY = event.clientY
    let moved = false

    try { token.setPointerCapture(event.pointerId) } catch (_) {}

    const move = (e) => {
      if (!moved && Math.hypot(e.clientX - startX, e.clientY - startY) < 4) return
      moved = true
      token.classList.add("dragging")
      token.style.position = "fixed"
      token.style.left = `${e.clientX}px`
      token.style.top = `${e.clientY}px`
    }

    const end = (e) => {
      token.removeEventListener("pointermove", move)
      token.removeEventListener("pointerup", end)
      token.removeEventListener("pointercancel", end)
      token.classList.remove("dragging")
      token.style.position = ""

      // Stop the map from treating this as a "place a clue" click
      this.surfaceTarget.dataset.tokenDropAt = Date.now()

      if (!moved) {
        this.restore(token)
        return
      }

      const box = this.surfaceTarget.getBoundingClientRect()
      const inside = e.clientX >= box.left && e.clientX <= box.right && e.clientY >= box.top && e.clientY <= box.bottom

      if (inside) {
        const x = ((e.clientX - box.left) / box.width) * 100
        const y = ((e.clientY - box.top) / box.height) * 100
        this.placeOnMap(token, x, y)
        this.save("", { member_id: token.dataset.memberId, x_percent: x.toFixed(1), y_percent: y.toFixed(1) })
      } else if (token.parentElement === this.surfaceTarget) {
        this.placeInTray(token)
        this.save("/remove", { member_id: token.dataset.memberId })
      } else {
        this.restore(token)
      }
    }

    token.addEventListener("pointermove", move)
    token.addEventListener("pointerup", end)
    token.addEventListener("pointercancel", end)
  }

  // Put a token back where it was before a cancelled drag
  restore(token) {
    if (token.parentElement === this.surfaceTarget) {
      token.style.left = token.dataset.left || token.style.left
      token.style.top = token.dataset.top || token.style.top
    } else {
      token.style.left = ""
      token.style.top = ""
    }
  }

  placeOnMap(token, x, y) {
    token.style.left = `${x}%`
    token.style.top = `${y}%`
    token.dataset.left = token.style.left
    token.dataset.top = token.style.top
    if (token.parentElement !== this.surfaceTarget) this.surfaceTarget.appendChild(token)
  }

  placeInTray(token) {
    token.style.left = ""
    token.style.top = ""
    delete token.dataset.left
    delete token.dataset.top
    this.trayTarget.appendChild(token)
  }

  async save(suffix, fields) {
    const body = new FormData()
    Object.entries(fields).forEach(([key, value]) => body.append(key, value))

    const response = await fetch(this.urlValue + suffix, {
      method: "POST",
      body,
      headers: { Accept: "application/json" },
      credentials: "same-origin",
    }).catch(() => null)

    if (!response || !response.ok) window.location.reload()
  }
}
