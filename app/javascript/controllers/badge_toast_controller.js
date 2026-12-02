import { Controller } from "@hotwired/stimulus"
import { pixelBurst } from "controllers/pixel_burst"

// "New badge" toast: slides up gently, drops a little pixel confetti, then fades away by itself.
export default class extends Controller {
  static values = { delay: { type: Number, default: 900 }, duration: { type: Number, default: 6000 } }

  connect() {
    const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches

    // Wait a moment so the streak animation (if any) gets its turn first
    this.showTimer = setTimeout(() => {
      this.element.classList.add("is-in")
      if (!reduceMotion) {
        this.stopBurst = pixelBurst(this.element.querySelector(".rm-badge-toast__art") || this.element,
                                    { count: 24, speed: 3.5, duration: 1400 })
      }
    }, reduceMotion ? 0 : this.delayValue)

    this.hideTimer = setTimeout(() => this.close(), this.delayValue + this.durationValue)
  }

  disconnect() {
    clearTimeout(this.showTimer)
    clearTimeout(this.hideTimer)
    this.stopBurst?.()
  }

  close() {
    this.element.classList.remove("is-in")
    this.element.addEventListener("transitionend", () => this.element.remove(), { once: true })
    setTimeout(() => this.element.remove(), 500) // in case the transition doesn't fire
  }
}
