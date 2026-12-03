import { Controller } from "@hotwired/stimulus"
import Swiper from "swiper"

export default class extends Controller {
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
      loop: true,
    })
  }

  disconnect() {
    this.swiper?.destroy(true, true)
    this.swiper = undefined
  }

}
