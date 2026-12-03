import { Controller } from "@hotwired/stimulus"

// Flash banners (notice / alert): fade out and remove themselves after a few seconds.
// Uses Bootstrap's "fade show" classes, so the close button keeps working as before.
export default class extends Controller {
  static values = { after: { type: Number, default: 5000 } }

  connect() {
    this.timer = setTimeout(() => this.dismiss(), this.afterValue)
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  dismiss() {
    this.element.classList.remove("show")
    this.element.addEventListener("transitionend", () => this.element.remove(), { once: true })
    setTimeout(() => this.element.remove(), 400) // in case the transition doesn't fire
  }
}
