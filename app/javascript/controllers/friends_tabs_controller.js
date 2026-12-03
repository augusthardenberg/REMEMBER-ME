import { Controller } from "@hotwired/stimulus"

// Switches the friends page between the search form and incoming friend requests
export default class extends Controller {
  static targets = ["tab", "panel"]

  show({ params: { panel } }) {
    this.tabTargets.forEach((tab) => {
      const active = tab.dataset.panel === panel
      tab.classList.toggle("is-active", active)
      tab.setAttribute("aria-selected", active)
    })
    this.panelTargets.forEach((el) => { el.hidden = el.dataset.panel !== panel })
  }
}
