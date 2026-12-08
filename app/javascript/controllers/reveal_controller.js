import { Controller } from "@hotwired/stimulus"
import { saveDiscovery } from "controllers/discover"

// Reveals today's friend: un-blurs the photo, swaps the text and unlocks the CTA
export default class extends Controller {
  static targets = ["box", "text", "cta"]
  static values = { name: String, url: String }

  reveal() {
    if (this.boxTarget.classList.contains("is-revealed")) return

    this.boxTarget.classList.add("is-revealed")
    saveDiscovery(this.urlValue, "name")
    this.boxTarget.setAttribute("aria-label", `Today's friend is ${this.nameValue}`)

    setTimeout(() => {
      this.textTarget.innerHTML = ""
      const line = document.createElement("span")
      line.className = "rm-challenge__reveal-line"
      line.append("Today's friend to connect with is ")
      const strong = document.createElement("strong")
      strong.textContent = this.nameValue
      line.append(strong)
      this.textTarget.append(line)

      this.ctaTarget.classList.add("is-active")
      this.ctaTarget.removeAttribute("aria-disabled")
      this.ctaTarget.removeAttribute("tabindex")
    }, 450)
  }
}
