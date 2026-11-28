import { Controller } from "@hotwired/stimulus"

// Clickable scene map.
//
// Everyone: clicking a pin shows that clue's details (a hidden panel rendered by the server).
// Keeper (editable): clicking empty map space drops a ghost pin and fills the new-clue
// form's x/y fields with the click position as a percentage of the map size.
export default class extends Controller {
  static targets = ["surface", "pin", "detail", "empty", "ghost", "xField", "yField", "newTitle", "newForm"]
  static values = { editable: Boolean, selected: Number }

  connect() {
    if (this.selectedValue) {
      this.show(this.selectedValue)
    }
  }

  place(event) {
    if (!this.editableValue) return
    if (event.target.closest("[data-scene-map-target='pin'], .token")) return
    if (Date.now() - Number(this.surfaceTarget.dataset.tokenDropAt || 0) < 400) return

    const box = this.surfaceTarget.getBoundingClientRect()
    const x = this.clamp(((event.clientX - box.left) / box.width) * 100)
    const y = this.clamp(((event.clientY - box.top) / box.height) * 100)

    this.xFieldTargets.forEach((field) => (field.value = x.toFixed(1)))
    this.yFieldTargets.forEach((field) => (field.value = y.toFixed(1)))

    if (this.hasGhostTarget) {
      this.ghostTarget.style.left = `${x}%`
      this.ghostTarget.style.top = `${y}%`
      this.ghostTarget.hidden = false
    }

    if (this.hasNewFormTarget) {
      this.newFormTarget.open = true
      this.newFormTarget.scrollIntoView({ behavior: "smooth", block: "nearest" })
    }

    if (this.hasNewTitleTarget) {
      this.newTitleTarget.focus({ preventScroll: true })
    }
  }

  select(event) {
    event.stopPropagation()
    const clueId = Number(event.currentTarget.dataset.clueId)
    this.show(clueId)

    // Remember the selection in the URL so a live refresh (or reload) keeps it open
    const url = new URL(window.location.href)
    url.searchParams.set("clue", clueId)
    window.history.replaceState(window.history.state, "", url)
  }

  show(clueId) {
    let found = false

    this.pinTargets.forEach((pin) => {
      pin.classList.toggle("selected", Number(pin.dataset.clueId) === clueId)
    })

    this.detailTargets.forEach((detail) => {
      const match = Number(detail.dataset.clueId) === clueId
      detail.hidden = !match
      if (match) found = true
    })

    if (this.hasEmptyTarget) {
      this.emptyTarget.hidden = found
    }
  }

  clamp(value) {
    return Math.min(100, Math.max(0, value))
  }
}
