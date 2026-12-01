import { Controller } from "@hotwired/stimulus"

// Opens and closes the phone menu. Esc closes it, and it always starts closed on a new page.
export default class extends Controller {
  static targets = ["button"]

  toggle() {
    this.setOpen(!this.element.classList.contains("is-open"))
  }

  close() {
    this.setOpen(false)
  }

  closeOnEscape(event) {
    if (event.key === "Escape") this.close()
  }

  setOpen(open) {
    this.element.classList.toggle("is-open", open)
    this.buttonTarget.setAttribute("aria-expanded", String(open))
  }
}