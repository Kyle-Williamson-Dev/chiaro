 import { Controller } from "@hotwired/stimulus"

// Full-screen gallery viewer.
// Tap a photo to open; arrows, arrow keys or swipe to move; Esc, × or tap outside to close.
export default class extends Controller {
  static targets = ["item", "dialog", "image", "count"]

  connect() {
    if (this.itemTargets.length < 2) this.dialogTarget.classList.add("lightbox--single")
  }

  open({ params: { index } }) {
    this.index = index
    this.show()
    this.dialogTarget.showModal()
    document.body.style.overflow = "hidden"
  }

  close() {
    this.dialogTarget.close()
  }

  // Runs however the dialog closes, including Esc.
  closed() {
    document.body.style.overflow = ""
  }

  next() { this.go(1) }
  prev() { this.go(-1) }

  go(step) {
    const count = this.itemTargets.length
    this.index = (this.index + step + count) % count
    this.show()
  }

  show() {
    this.imageTarget.src = this.itemTargets[this.index].dataset.full
    this.countTarget.textContent = `${this.index + 1} / ${this.itemTargets.length}`
    this.preload(this.index + 1)
    this.preload(this.index - 1)
  }

  // Load the neighbors in the background so swiping feels instant.
  preload(i) {
    const count = this.itemTargets.length
    new Image().src = this.itemTargets[(i + count) % count].dataset.full
  }

  key(event) {
    if (!this.dialogTarget.open) return
    if (event.key === "ArrowRight") this.next()
    if (event.key === "ArrowLeft") this.prev()
  }

  // A click on the dark area around the photo closes it.
  backdrop(event) {
    if (event.target === this.dialogTarget) this.close()
  }

  touchStart(event) {
    this.startX = event.changedTouches[0].clientX
  }

  touchEnd(event) {
    const dx = event.changedTouches[0].clientX - this.startX
    if (Math.abs(dx) > 50) dx < 0 ? this.next() : this.prev()
  }
}