import { Controller } from "@hotwired/stimulus"
import { loadAiSettings, postWithAiKey } from "ai_settings_store"

// Keeper tool: paste scenario text, get suggested clues, add the ones you like as hidden clues.
export default class extends Controller {
  static targets = ["text", "button", "status", "results", "setup"]
  static values = { url: String, createUrl: String }

  connect() {
    const ready = Boolean(loadAiSettings().apiKey)
    this.setupTarget.hidden = ready
  }

  async suggest() {
    if (!loadAiSettings().apiKey) {
      this.setupTarget.hidden = false
      return
    }

    this.buttonTarget.disabled = true
    this.say("Reading the scenario…")
    this.resultsTarget.innerHTML = ""

    const result = await postWithAiKey(this.urlValue, { scenario_text: this.textTarget.value })
    this.buttonTarget.disabled = false

    if (!result.ok) {
      this.say(result.error || "Something went wrong.", true)
      return
    }

    this.say(result.clues.length ? `${result.clues.length} suggestions. Add the ones you want; they start hidden.` : "No clues found in that text.")
    if (result.scene_description) this.resultsTarget.appendChild(this.descriptionCard(result.scene_description))
    result.clues.forEach((clue) => this.resultsTarget.appendChild(this.clueCard(clue)))
  }

  descriptionCard(text) {
    const card = this.element.ownerDocument.createElement("div")
    card.className = "suggestion"
    card.append(this.el("div", "eyebrow", "Suggested scene description"), this.el("p", "handout", text))
    const button = this.el("button", "btn-sm btn-secondary", "Put in Edit scene")
    button.type = "button"
    button.addEventListener("click", () => {
      const field = document.getElementById("scene_description")
      if (!field) return
      field.value = text
      field.closest("details").open = true
      field.focus()
    })
    card.append(button)
    return card
  }

  clueCard(clue) {
    const form = document.createElement("form")
    form.className = "suggestion"
    form.method = "post"
    form.action = this.createUrlValue

    const fields = { title_param: clue.title, description_param: clue.description, x_percent_param: clue.x_percent, y_percent_param: clue.y_percent, image_param: "", reveal_to_all_param: "0" }
    Object.entries(fields).forEach(([name, value]) => {
      const input = document.createElement("input")
      input.type = "hidden"
      input.name = name
      input.value = value
      form.append(input)
    })

    form.append(
      this.el("div", "eyebrow", `Suggested clue · at ${clue.x_percent}%, ${clue.y_percent}%`),
      this.el("h3", null, clue.title),
      this.el("p", "handout", clue.description),
    )
    const button = this.el("button", "btn-sm", "Add as hidden clue")
    button.type = "submit"
    form.append(button)
    return form
  }

  el(tag, className, text) {
    const node = document.createElement(tag)
    if (className) node.className = className
    node.textContent = text
    return node
  }

  say(text, isError) {
    this.statusTarget.hidden = false
    this.statusTarget.textContent = text
    this.statusTarget.style.color = isError ? "var(--danger)" : "var(--muted)"
  }
}
