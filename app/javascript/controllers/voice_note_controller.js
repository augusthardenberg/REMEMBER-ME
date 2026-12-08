import { Controller } from "@hotwired/stimulus"

// Voice message player inside a chat bubble (chats#show).
// The native <audio controls> draws its own grey pill (and iPhone Safari can't restyle it),
// so the <audio> stays hidden and this draws play/pause, a progress bar and the time
// in the bubble's own colours.
export default class extends Controller {
  static targets = ["audio", "toggle", "icon", "bar", "fill", "time"]
  static values = { duration: Number } // seconds, saved when it was recorded

  connect() {
    this.showTime(this.knownDuration())
  }

  disconnect() {
    this.audioTarget.pause()
  }

  toggle() {
    const audio = this.audioTarget
    if (audio.paused) {
      // Only one voice note at a time
      document.querySelectorAll("audio").forEach(a => { if (a !== audio) a.pause() })
      audio.play()
    } else {
      audio.pause()
    }
  }

  played() { this.setIcon(true) }
  paused() { this.setIcon(false) }

  ended() {
    this.setIcon(false)
    this.fillTarget.style.width = "0%"
    this.showTime(this.knownDuration())
  }

  update() {
    const audio = this.audioTarget
    const total = this.knownDuration()
    if (total) this.fillTarget.style.width = `${Math.min(100, (audio.currentTime / total) * 100)}%`
    this.showTime(audio.paused && audio.currentTime === 0 ? total : audio.currentTime)
  }

  // Tap / click on the bar jumps there
  seek(event) {
    const total = this.knownDuration()
    if (!total) return
    const rect = this.barTarget.getBoundingClientRect()
    const ratio = Math.min(1, Math.max(0, (event.clientX - rect.left) / rect.width))
    this.audioTarget.currentTime = ratio * total
    this.update()
  }

  knownDuration() {
    const d = this.audioTarget.duration
    return Number.isFinite(d) && d > 0 ? d : this.durationValue
  }

  setIcon(playing) {
    this.iconTarget.classList.toggle("fa-play", !playing)
    this.iconTarget.classList.toggle("fa-pause", playing)
    this.toggleTarget.setAttribute("aria-label", playing ? "Pause voice message" : "Play voice message")
  }

  showTime(seconds) {
    const s = Math.floor(seconds || 0)
    this.timeTarget.textContent = `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`
  }
}
