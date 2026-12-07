import { Controller } from "@hotwired/stimulus"

// Voice messages: 🎤 starts recording, ✈️ sends it, 🗑️ throws it away.
// The recording goes into the same `media` file input as photos and is sent with the normal form,
// so the controller, validation and direct upload are all reused.
// Needs HTTPS (or localhost) for the microphone.
export default class extends Controller {
  static targets = ["file", "timer", "duration"]
  static values = { max: { type: Number, default: 120 } } // seconds

  async start() {
    try {
      this.stream = await navigator.mediaDevices.getUserMedia({ audio: true })
    } catch {
      this.element.querySelector(".rm-chat__input").placeholder = "Allow the microphone to send voice messages"
      return
    }
    // Chrome/Android record webm, Safari/iPhone mp4
    const mimeType = ["audio/webm;codecs=opus", "audio/mp4"].find(t => MediaRecorder.isTypeSupported(t))
    this.recorder = new MediaRecorder(this.stream, mimeType ? { mimeType } : {})
    this.chunks = []
    this.recorder.ondataavailable = e => { if (e.data.size) this.chunks.push(e.data) }
    this.recorder.onstop = () => this.finish()
    this.recorder.start()

    this.startedAt = Date.now()
    this.timerTarget.textContent = "0:00"
    this.element.classList.add("is-recording")
    this.tick = setInterval(() => this.updateTimer(), 250)
  }

  send() { this.keep = true; this.stop() }
  cancel() { this.keep = false; this.stop() }

  stop() {
    clearInterval(this.tick)
    this.element.classList.remove("is-recording")
    if (this.recorder?.state === "recording") this.recorder.stop()
  }

  finish() {
    this.stream.getTracks().forEach(t => t.stop()) // turns off the red mic indicator
    if (!this.keep || this.chunks.length === 0) return

    const type = this.recorder.mimeType
    const ext = type.includes("mp4") ? "m4a" : "webm"
    const file = new File(this.chunks, `voice-${Date.now()}.${ext}`, { type: type.split(";")[0] })
    const dt = new DataTransfer()
    dt.items.add(file)
    this.fileTarget.files = dt.files
    this.durationTarget.value = Math.round((Date.now() - this.startedAt) / 1000)
    this.element.requestSubmit()
  }

  updateTimer() {
    const s = Math.floor((Date.now() - this.startedAt) / 1000)
    this.timerTarget.textContent = `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`
    if (s >= this.maxValue) this.send()
  }

  disconnect() { this.cancel() }
}
