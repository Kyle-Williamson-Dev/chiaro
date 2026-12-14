import { Controller } from "@hotwired/stimulus"

// Opens and closes the phone menu and the account menu (a <details> element).
// Esc closes both, a click outside closes the account menu, and both always
// start closed on a new page.
export default class extends Controller {
  static targets = ["button", "account"]

  toggle() {
    this.setOpen(!this.element.classList.contains("is-open"))
  }

  close() {
    this.setOpen(false)
    this.closeAccount()
  }

  closeOnEscape(event) {
    if (event.key === "Escape") this.close()
  }

  closeAccountOutside(event) {
    if (this.hasAccountTarget && !this.accountTarget.contains(event.target)) this.closeAccount()
  }

  closeAccount() {
    if (this.hasAccountTarget) this.accountTarget.open = false
  }

  setOpen(open) {
    this.element.classList.toggle("is-open", open)
    this.buttonTarget.setAttribute("aria-expanded", String(open))
  }
}