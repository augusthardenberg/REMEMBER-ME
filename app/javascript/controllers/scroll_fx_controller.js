import { Controller } from "@hotwired/stimulus"

// Scroll-linked animations: sets --p on each item, from 0 (its top just entering the bottom of
// the screen) to 1 (its top at `end` of the screen height). CSS turns --p into the motion.
// Positions come from offsetTop, which ignores transforms, so an item moving doesn't feed back
// into its own progress. Hidden items are skipped; a resize recomputes everything.
export default class extends Controller {
  static targets = ["item"]
  static values = { end: { type: Number, default: 0.55 } }

  connect() {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.itemTargets.forEach((el) => el.style.setProperty("--p", 1))
      return
    }
    this.onScroll = () => {
      if (this.frame) return
      this.frame = requestAnimationFrame(() => {
        this.frame = null
        this.update()
      })
    }
    window.addEventListener("scroll", this.onScroll, { passive: true })
    window.addEventListener("resize", this.onScroll)
    this.update()
  }

  disconnect() {
    window.removeEventListener("scroll", this.onScroll)
    window.removeEventListener("resize", this.onScroll)
    cancelAnimationFrame(this.frame)
  }

  update() {
    const vh = window.innerHeight
    const span = vh * (1 - this.endValue)
    this.itemTargets.forEach((el) => {
      if (el.offsetParent === null) return
      const top = this.pageTop(el) - window.scrollY
      const p = Math.min(1, Math.max(0, (vh - top) / span))
      el.style.setProperty("--p", p.toFixed(3))
    })
  }

  pageTop(el) {
    let top = 0
    for (let node = el; node; node = node.offsetParent) top += node.offsetTop
    return top
  }
}
