import { Controller } from "@hotwired/stimulus"

// Submits the search form while typing (debounced), so results update after every letter
export default class extends Controller {
  static values = { delay: { type: Number, default: 250 } }

  search() {
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.element.requestSubmit(), this.delayValue)
  }

  disconnect() {
    clearTimeout(this.timeout)
  }
}
