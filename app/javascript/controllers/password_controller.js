import { Controller } from "@hotwired/stimulus"

// Show/hide a password field
export default class extends Controller {
  static targets = ["input", "toggle"]

  toggle() {
    const show = this.inputTarget.type === "password"
    this.inputTarget.type = show ? "text" : "password"
    this.toggleTarget.textContent = show ? "Hide" : "Show"
    this.toggleTarget.setAttribute("aria-pressed", show)
    this.inputTarget.focus()
  }
}
