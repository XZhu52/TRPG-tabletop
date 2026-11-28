import { Controller } from "@hotwired/stimulus"
import { loadAiSettings, saveAiSettings, forgetAiSettings, postWithAiKey } from "ai_settings_store"

export default class extends Controller {
  static targets = ["provider", "model", "modelOptions", "key", "keyHint", "status"]
  static values = { providers: Object }

  connect() {
    const saved = loadAiSettings()
    if (saved.provider && this.providersValue[saved.provider]) this.providerTarget.value = saved.provider
    this.fillModels(saved.model)
    this.keyTarget.value = saved.apiKey || ""
    if (saved.apiKey) this.say(`A ${this.providersValue[this.providerTarget.value].name} key is saved in this browser.`)
  }

  providerChanged() {
    this.fillModels(null)
  }

  fillModels(selected) {
    const provider = this.providersValue[this.providerTarget.value]
    this.modelOptionsTarget.innerHTML = ""
    provider.models.forEach((name) => {
      const option = document.createElement("option")
      option.value = name
      this.modelOptionsTarget.appendChild(option)
    })
    this.modelTarget.value = selected || provider.default_model
    this.keyHintTarget.textContent = provider.key_hint
  }

  current() {
    return { provider: this.providerTarget.value, model: this.modelTarget.value.trim(), apiKey: this.keyTarget.value.trim() }
  }

  save(event) {
    event.preventDefault()
    saveAiSettings(this.current())
    this.say("Saved in this browser.", "success")
  }

  async test() {
    saveAiSettings(this.current())
    this.say("Testing…")
    const result = await postWithAiKey("/ai/test")
    if (result.ok) this.say(`Connected. ${result.model} answered.`, "success")
    else this.say(result.error || "The test failed.", "error")
  }

  forget() {
    forgetAiSettings()
    this.keyTarget.value = ""
    this.say("Key removed from this browser.")
  }

  say(text, tone) {
    this.statusTarget.hidden = false
    this.statusTarget.textContent = text
    this.statusTarget.style.color = tone === "error" ? "var(--danger)" : tone === "success" ? "var(--success)" : "var(--muted)"
  }
}
