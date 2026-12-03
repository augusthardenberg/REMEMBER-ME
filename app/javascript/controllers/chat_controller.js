import { Controller } from "@hotwired/stimulus"

// Chat conversation (chats#show)
// - keeps the newest message in view (on load, after sending, after a morph adds messages)
// - pins the page to the *visual* viewport so on iPhone the header and the input stay
//   visible with the keyboard open and only the messages scroll (100dvh ignores the keyboard)
// - lights up the send button once there's something to send
export default class extends Controller {
  static targets = ["scroller", "message", "form", "input", "send"]

  connect() {
    this.root = document.documentElement
    this.onViewport = this.onViewport.bind(this)
    window.visualViewport?.addEventListener("resize", this.onViewport)
    window.visualViewport?.addEventListener("scroll", this.onViewport)
    this.onViewport()

    this.toggle()
    this.scrollToBottom(false)
    // Only animate scrolls for messages that arrive after the first paint
    requestAnimationFrame(() => { this.ready = true })
  }

  disconnect() {
    window.visualViewport?.removeEventListener("resize", this.onViewport)
    window.visualViewport?.removeEventListener("scroll", this.onViewport)
    this.root.style.removeProperty("--rm-vv-height")
    this.root.style.removeProperty("--rm-vv-top")
    this.root.classList.remove("rm-keyboard-open")
  }

  // A new bubble appeared (morph refresh after sending)
  messageTargetConnected() {
    this.scrollToBottom(this.ready)
  }

  onViewport() {
    const vv = window.visualViewport
    if (!vv) return

    const wasAtBottom = this.isNearBottom()
    this.root.style.setProperty("--rm-vv-height", `${vv.height}px`)
    this.root.style.setProperty("--rm-vv-top", `${vv.offsetTop}px`)
    this.root.classList.toggle("rm-keyboard-open", window.innerHeight - vv.height > 120)
    if (wasAtBottom) this.scrollToBottom(false)
  }

  // Input focused: iOS animates the keyboard in; follow it down once it settles
  settle() {
    setTimeout(() => this.scrollToBottom(true), 300)
  }

  toggle() {
    if (!this.hasSendTarget) return
    this.sendTarget.classList.toggle("is-ready", this.inputTarget.value.trim().length > 0)
  }

  sent(event) {
    if (!event.detail.success) return
    this.formTarget.reset()
    this.toggle()
  }

  isNearBottom() {
    if (!this.hasScrollerTarget) return true
    const el = this.scrollerTarget
    return el.scrollHeight - el.scrollTop - el.clientHeight < 80
  }

  scrollToBottom(smooth) {
    if (!this.hasScrollerTarget) return
    requestAnimationFrame(() => {
      const el = this.scrollerTarget
      el.scrollTo({ top: el.scrollHeight, behavior: smooth ? "smooth" : "auto" })
    })
  }
}
