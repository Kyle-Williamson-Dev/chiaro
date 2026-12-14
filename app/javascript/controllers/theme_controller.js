import { Controller } from "@hotwired/stimulus"

// Dark / Light / Match device switch (app/views/shared/_theme_toggle).
// Saves the choice in this browser under "chiaro-theme"; "Match device"
// removes it. The inline script in layouts/_theme_script reads the same
// key on every page load, before anything draws.
const STORAGE_KEY = "chiaro-theme"
const deviceQuery = window.matchMedia("(prefers-color-scheme: light)")

export default class extends Controller {
  static targets = ["option"]

  connect() {
    this.highlight()
  }

  choose({ params: { choice } }) {
    try {
      if (choice === "auto") localStorage.removeItem(STORAGE_KEY)
      else localStorage.setItem(STORAGE_KEY, choice)
    } catch (e) {
      // Private browsing can block storage; the theme still changes for this page.
    }

    const theme = choice === "auto" ? (deviceQuery.matches ? "light" : "dark") : choice
    document.documentElement.setAttribute("data-theme", theme)
    this.highlight(choice)
  }

  highlight(choice = this.savedChoice()) {
    this.optionTargets.forEach((button) => {
      button.setAttribute("aria-pressed", String(button.dataset.themeChoiceParam === choice))
    })
  }

  savedChoice() {
    let saved = null
    try { saved = localStorage.getItem(STORAGE_KEY) } catch (e) {}
    return saved === "light" || saved === "dark" ? saved : "auto"
  }
}
