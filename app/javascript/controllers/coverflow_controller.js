import { Controller } from "@hotwired/stimulus"
import Swiper from "swiper"

// data-coverflow-loop-value="false" for short lists (Swiper's loop needs more slides than are shown)
export default class extends Controller {
  static values = { loop: { type: Boolean, default: true } }

  connect() {
    const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches

    this.swiper = new Swiper(this.element, {
      effect: "coverflow",
      grabCursor: true,
      centeredSlides: true,
      slidesPerView: "auto",
      speed: reduceMotion ? 0 : 300,
      coverflowEffect: { rotate: 40, stretch: 0, depth: 120, modifier: 1, slideShadows: false },
      pagination: { el: this.element.querySelector(".swiper-pagination"), clickable: true },
      a11y: { enabled: true },
      loop: this.loopValue,
      // Re-measure when a hidden parent is shown (the Wrapped runners start hidden), or the 3D tilt never applies
      observer: true,
      observeParents: true,
    })
  }

  disconnect() {
    this.swiper?.destroy(true, true)
    this.swiper = undefined
  }

}
