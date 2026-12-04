import { Controller } from "@hotwired/stimulus"

// Home "Wrapped" card (pages/_wrapped.html.erb).
// Tap the paper several times: each tap shakes it and opens the zigzag tear a bit more, with
// bright light (never the friend) glowing through. The last tap rips the halves apart, a beam of
// light sweeps the mysterious background away and your #1 friend pops in. Then the rest unlocks.
// Nothing is remembered: every page load starts wrapped again.
export default class extends Controller {
  static targets = ["stage", "card", "paper", "prize", "more", "hint"]
  static values = { taps: { type: Number, default: 7 } }

  connect() {
    this.reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    this.timers = []
    this.reset() // also covers Turbo restoring a cached snapshot of an opened card (back button)
  }

  disconnect() {
    this.timers.forEach(clearTimeout)
  }

  tap() {
    if (this.opened) return
    this.count += 1
    const progress = this.count / this.tapsValue
    this.cardTarget.style.setProperty("--tear", progress.toFixed(3))
    this.hintTargets.forEach((hint) => { hint.textContent = this.hintFor(progress) })
    this.shake(progress)
    navigator.vibrate?.(10 + Math.round(progress * 30))
    if (this.count >= this.tapsValue) this.open({ animate: !this.reduceMotion })
  }

  // --- private ---------------------------------------------------------

  open({ animate }) {
    this.opened = true
    this.paperTarget.disabled = true
    this.prizeTarget.removeAttribute("aria-hidden")

    const classes = this.element.classList
    if (!animate) {
      classes.add("is-happy", "is-open")
      this.unlock()
      return
    }

    classes.add("is-tearing")                                  // halves fly apart
    this.later(150, () => classes.add("is-beaming"))           // beam of light sweeps across
    this.later(600, () => classes.add("is-happy"))             // swapped while the beam covers the stage
    this.later(700, () => classes.add("is-open"))              // the friend pops in
    this.later(1400, () => {
      classes.remove("is-tearing", "is-beaming")
      this.unlock()
    })
  }

  reset() {
    this.opened = false
    this.count = 0
    this.element.classList.remove("is-tearing", "is-beaming", "is-happy", "is-open")
    this.cardTarget.style.removeProperty("--tear")
    this.cardTarget.classList.remove("is-shaking")
    this.paperTarget.disabled = false
    this.prizeTarget.setAttribute("aria-hidden", "true")
    this.hintTargets.forEach((hint) => { hint.textContent = "Tap to tear it open" })
    this.moreTarget.hidden = true
  }

  unlock() {
    this.moreTarget.hidden = false
    // Swiper (coverflow) and scroll-fx measured the hidden content as empty: make them re-measure
    window.dispatchEvent(new Event("resize"))
  }

  shake(progress) {
    if (this.reduceMotion) return
    const card = this.cardTarget
    card.style.setProperty("--shake", `${(2 + progress * 7).toFixed(1)}px`)
    card.classList.remove("is-shaking")
    void card.offsetWidth // restart the animation on every tap
    card.classList.add("is-shaking")
  }

  hintFor(progress) {
    if (progress >= 1) return "Here it comes!"
    if (progress >= 0.7) return "Almost there!"
    if (progress >= 0.35) return "It's tearing!"
    return "Keep tapping…"
  }

  later(ms, fn) {
    this.timers.push(setTimeout(fn, ms))
  }
}
