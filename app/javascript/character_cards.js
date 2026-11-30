// Character cards: anything with data-open-character="<member id>" opens <dialog id="character_<id>">.
// Delegated so it also works for chat lines that arrive live.
document.addEventListener("click", (event) => {
  const opener = event.target.closest("[data-open-character]")
  if (opener) {
    const dialog = document.getElementById(`character_${opener.dataset.openCharacter}`)
    if (dialog && !dialog.open) {
      event.preventDefault()
      dialog.showModal()
    }
    return
  }

  if (event.target.closest("[data-close-dialog]")) {
    event.target.closest("dialog")?.close()
    return
  }

  // Click on the dim backdrop closes the card
  if (event.target.tagName === "DIALOG" && event.target.classList.contains("character-card")) {
    const box = event.target.getBoundingClientRect()
    const inside = event.clientX >= box.left && event.clientX <= box.right && event.clientY >= box.top && event.clientY <= box.bottom
    if (!inside) event.target.close()
  }
})
