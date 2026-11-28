import { Controller } from "@hotwired/stimulus"

// Table talk: sends messages without reloading the page, marks my own lines,
// and keeps the newest message in view.
export default class extends Controller {
  static targets = ["scroll", "input", "error", "line"]
  static values = { url: String }

  connect() {
    this.me = document.querySelector("meta[name='current-user-id']")?.content
    this.scrollToBottom()
  }

  lineTargetConnected(line) {
    if (this.me && line.dataset.authorUserId === this.me) line.classList.add("mine")
    this.element.querySelector(".chat-empty")?.remove()
    this.scrollToBottom()
  }

  async send(event) {
    event.preventDefault()
    const form = event.target
    const body = this.inputTarget.value.trim()
    if (!body) return

    const formData = new FormData(form)
    this.errorTarget.hidden = true
    this.inputTarget.value = ""

    const response = await fetch(this.urlValue, {
      method: "POST",
      body: formData,
      headers: { Accept: "application/json" },
      credentials: "same-origin",
    }).catch(() => null)

    if (!response || !response.ok) {
      const data = response ? await response.json().catch(() => ({})) : {}
      this.errorTarget.textContent = data.error || "Couldn't send that. Check your connection."
      this.errorTarget.hidden = false
      this.inputTarget.value = body
    }

    this.inputTarget.focus()
  }

  scrollToBottom() {
    if (this.hasScrollTarget) this.scrollTarget.scrollTop = this.scrollTarget.scrollHeight
  }
}
