import { Controller } from "@hotwired/stimulus"

// Chat conversation (chats#show)
// - keeps the newest message in view (on load, after sending, after a morph adds messages)
// - pins the page to the *visual* viewport so on iPhone the header and the input stay
//   visible with the keyboard open and only the messages scroll (100dvh ignores the keyboard)
// - lights up the send button once there's something to send (text, a photo or a video)
// - photo preview before sending, "sending…" state while it uploads
export default class extends Controller {
  static targets = ["scroller", "message", "form", "input", "send", "media", "preview", "duration"]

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

  hasContent() {
    const hasText = this.inputTarget.value.trim().length > 0
    const hasMedia = this.hasMediaTarget && this.mediaTarget.files.length > 0
    return hasText || hasMedia
  }

  toggle() {
    if (!this.hasSendTarget) return
    this.sendTarget.classList.toggle("is-ready", this.hasContent())
    this.formTarget.classList.toggle("has-content", this.hasContent())
  }

  // Nothing typed and no photo: don't send (the text field isn't `required` anymore)
  guard(event) {
    if (!this.hasContent()) event.preventDefault()
  }

  // Photos take a moment to upload: spinner on the send button, no double sends
  sending() {
    this.sendTarget.disabled = true
    this.sendTarget.classList.add("is-sending")
  }

  progress(event) {
    this.sendTarget.style.setProperty("--progress", `${event.detail.progress}%`)
  }

  sent(event) {
    this.sendTarget.style.removeProperty("--progress")
    this.sendTarget.disabled = false
    this.sendTarget.classList.remove("is-sending")
    this.resetDirectUpload()
    if (!event.detail.success) return
    this.formTarget.reset() // also empties the file input
    this.preview()
    this.durationTarget.value = ""
  }

  // Active Storage direct upload leaves a hidden input holding the uploaded blob's signed id and
  // disables the file input. The composer is turbo-permanent, so both outlive the send: the next
  // voice note / photo would go into a disabled input and the old blob id would be sent again.
  resetDirectUpload() {
    if (!this.hasMediaTarget) return
    const name = this.mediaTarget.name
    this.formTarget.querySelectorAll(`input[type="hidden"]`).forEach(input => {
      if (input.name === name) input.remove()
    })
    this.mediaTarget.disabled = false
  }

  // Photo or video picked: show it above the input before sending.
  // Voice notes (recorder_controller.js) send straight away, so they get no preview.
  preview() {
    if (!this.hasMediaTarget || !this.hasPreviewTarget) return this.toggle()

    const file = this.mediaTarget.files[0]
    const img = this.previewTarget.querySelector("img")
    const video = this.previewTarget.querySelector("video")
    for (const el of [img, video]) {
      if (el.src.startsWith("blob:")) URL.revokeObjectURL(el.src) // free the previous one
      el.removeAttribute("src")
      el.hidden = true
    }

    const visual = file && !file.type.startsWith("audio/")
    if (visual) {
      const el = file.type.startsWith("video/") ? video : img
      el.src = URL.createObjectURL(file)
      el.hidden = false
      if (el === video) video.onloadedmetadata = () => this.checkLength(video)
    }
    this.previewTarget.hidden = !visual
    this.toggle()
  }

  // Videos up to 1 minute: refuse longer ones before uploading 200 MB
  checkLength(video) {
    this.durationTarget.value = Math.round(video.duration)
    if (video.duration <= 60) return
    this.clearPhoto()
    this.inputTarget.placeholder = "Videos can be 1 minute max"
  }

  clearPhoto() {
    this.mediaTarget.value = ""
    this.durationTarget.value = ""
    this.preview()
  }

  // Photos load after the page and make the chat taller: stay at the newest message
  imageLoaded() {
    if (this.isNearBottom(400)) this.scrollToBottom(false)
  }

  isNearBottom(margin = 80) {
    if (!this.hasScrollerTarget) return true
    const el = this.scrollerTarget
    return el.scrollHeight - el.scrollTop - el.clientHeight < margin
  }

  scrollToBottom(smooth) {
    if (!this.hasScrollerTarget) return
    requestAnimationFrame(() => {
      const el = this.scrollerTarget
      el.scrollTo({ top: el.scrollHeight, behavior: smooth ? "smooth" : "auto" })
    })
  }
}
