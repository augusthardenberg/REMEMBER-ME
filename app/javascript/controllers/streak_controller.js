import { Controller } from "@hotwired/stimulus"
import { pixelBurst } from "controllers/pixel_burst"

// Plays once when the streak just went up (the header adds data-controller="streak").
// The pill pops, a "+1" floats up and a small burst of square, pixel-style sparks flies out.
export default class extends Controller {
  connect() {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return

    // Small delay so the page has painted before the celebration
    this.timer = setTimeout(() => this.celebrate(), 250)
  }

  disconnect() {
    clearTimeout(this.timer)
    clearTimeout(this.cleanup)
    this.stopBurst?.()
    this.plusOne?.remove()
  }

  celebrate() {
    this.element.classList.add("is-bumped")
    this.element.addEventListener("animationend", () => this.element.classList.remove("is-bumped"), { once: true })

    this.plusOne = document.createElement("span")
    this.plusOne.className = "rm-streak__plus"
    this.plusOne.textContent = "+1"
    this.plusOne.setAttribute("aria-hidden", "true")
    this.element.appendChild(this.plusOne)
    this.plusOne.addEventListener("animationend", () => this.plusOne.remove(), { once: true })

    this.stopBurst = pixelBurst(this.element)

    // Remove the trigger once done, so Turbo's page cache doesn't replay it on "back"
    this.cleanup = setTimeout(() => this.element.removeAttribute("data-controller"), 1300)
  }
}
