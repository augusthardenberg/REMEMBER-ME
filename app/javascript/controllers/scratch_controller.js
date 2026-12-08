import { Controller } from "@hotwired/stimulus"
import { saveDiscovery } from "controllers/discover"

// Scratch card: the more you scratch, the harder the card shakes.
// Past the threshold the foil dissolves, confetti bursts and the challenge pops in.
export default class extends Controller {
  static targets = ["card", "canvas", "prize", "bar", "skip", "actions"]
  static values = {
    threshold: { type: Number, default: 0.55 },
    brush: { type: Number, default: 26 },
    url: String,          // PATCH here once scratched, so it stays uncovered next time
    revealed: Boolean     // already scratched before: the view renders it uncovered, nothing to paint
  }

  connect() {
    this.reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    this.progress = 0
    this.revealed = this.revealedValue
    if (this.revealed) return

    this.ctx = this.canvasTarget.getContext("2d", { willReadFrequently: true })
    this.paintFoil()
    this.onResize = () => { if (!this.revealed) this.paintFoil() }
    window.addEventListener("resize", this.onResize)
  }

  disconnect() {
    window.removeEventListener("resize", this.onResize)
    cancelAnimationFrame(this.confettiFrame)
    this.confettiCanvas?.remove()
  }

  // --- Foil -------------------------------------------------------------

  paintFoil() {
    const canvas = this.canvasTarget
    const rect = canvas.getBoundingClientRect()
    const dpr = window.devicePixelRatio || 1
    canvas.width = Math.round(rect.width * dpr)
    canvas.height = Math.round(rect.height * dpr)
    const ctx = this.ctx
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
    this.w = rect.width
    this.h = rect.height

    ctx.globalCompositeOperation = "source-over"
    const grad = ctx.createLinearGradient(0, 0, this.w, this.h)
    grad.addColorStop(0, "#E2603A")
    grad.addColorStop(0.5, "#F08A5D")
    grad.addColorStop(1, "#C94E2B")
    ctx.fillStyle = grad
    ctx.fillRect(0, 0, this.w, this.h)

    // Subtle sparkle texture
    ctx.fillStyle = "rgba(255,255,255,0.18)"
    for (let i = 0; i < 70; i++) {
      ctx.beginPath()
      ctx.arc(Math.random() * this.w, Math.random() * this.h, Math.random() * 2 + 0.5, 0, Math.PI * 2)
      ctx.fill()
    }

    ctx.fillStyle = "#fff"
    ctx.textAlign = "center"
    ctx.textBaseline = "middle"
    ctx.font = "700 20px system-ui, sans-serif"
    ctx.fillText("Scratch here!", this.w / 2, this.h / 2 - 12)
    ctx.font = "400 14px system-ui, sans-serif"
    ctx.fillText("Today's challenge is hiding underneath", this.w / 2, this.h / 2 + 16)

    ctx.globalCompositeOperation = "destination-out"
    ctx.lineCap = "round"
    ctx.lineJoin = "round"
    ctx.lineWidth = this.brushValue * 2
  }

  // --- Scratching ------------------------------------------------------

  start(event) {
    if (this.revealed) return
    this.scratching = true
    this.canvasTarget.setPointerCapture?.(event.pointerId)
    this.last = this.point(event)
    this.scratchAt(this.last, this.last)
  }

  move(event) {
    if (!this.scratching || this.revealed) return
    event.preventDefault()
    const p = this.point(event)
    this.scratchAt(this.last, p)
    this.last = p

    this.moves = (this.moves || 0) + 1
    if (this.moves % 6 === 0) this.measure()
    this.shake()
  }

  end() {
    if (!this.scratching) return
    this.scratching = false
    this.measure()
    this.cardTarget.style.transform = ""
  }

  point(event) {
    const rect = this.canvasTarget.getBoundingClientRect()
    return { x: event.clientX - rect.left, y: event.clientY - rect.top }
  }

  scratchAt(from, to) {
    const ctx = this.ctx
    ctx.beginPath()
    ctx.moveTo(from.x, from.y)
    ctx.lineTo(to.x, to.y)
    ctx.stroke()
  }

  // Share of transparent pixels, sampled on a grid for speed
  measure() {
    const { width, height } = this.canvasTarget
    if (!width || !height) return
    const data = this.ctx.getImageData(0, 0, width, height).data
    const step = 12
    let cleared = 0, total = 0
    for (let y = 0; y < height; y += step) {
      for (let x = 0; x < width; x += step) {
        total++
        if (data[(y * width + x) * 4 + 3] < 128) cleared++
      }
    }
    this.progress = cleared / total
    const pct = Math.min(this.progress / this.thresholdValue, 1)
    this.barTarget.style.width = `${pct * 100}%`
    if (this.progress >= this.thresholdValue) this.reveal()
  }

  // Intensity grows with progress: barely a wobble at first, a real rattle near the end
  shake() {
    if (this.reduceMotion) return
    const intensity = Math.min(this.progress / this.thresholdValue, 1)
    const amp = 0.5 + intensity * 7        // px
    const rot = intensity * 2.5            // deg
    const rx = (Math.random() * 2 - 1) * amp
    const ry = (Math.random() * 2 - 1) * amp
    const rr = (Math.random() * 2 - 1) * rot
    this.cardTarget.style.transform = `translate(${rx}px, ${ry}px) rotate(${rr}deg)`
  }

  // --- Reveal -----------------------------------------------------------

  revealNow() {
    this.reveal()
  }

  reveal() {
    if (this.revealed) return
    this.revealed = true
    this.scratching = false
    this.cardTarget.style.transform = ""
    this.barTarget.style.width = "100%"

    this.cardTarget.classList.add("is-revealed")
    saveDiscovery(this.urlValue, "all")
    this.prizeTarget.removeAttribute("aria-hidden")
    this.canvasTarget.setAttribute("aria-hidden", "true")
    this.skipTarget.hidden = true

    setTimeout(() => {
      this.actionsTarget.hidden = false
      this.actionsTarget.classList.add("is-in")
    }, this.reduceMotion ? 0 : 500)

    if (!this.reduceMotion) this.confetti()
  }

  confetti() {
    const canvas = document.createElement("canvas")
    canvas.className = "rm-confetti"
    canvas.setAttribute("aria-hidden", "true")
    document.body.appendChild(canvas)
    this.confettiCanvas = canvas

    const dpr = window.devicePixelRatio || 1
    const W = window.innerWidth, H = window.innerHeight
    canvas.width = W * dpr
    canvas.height = H * dpr
    const ctx = canvas.getContext("2d")
    ctx.scale(dpr, dpr)

    const rect = this.cardTarget.getBoundingClientRect()
    const ox = rect.left + rect.width / 2
    const oy = rect.top + rect.height / 2
    const colors = ["#E2603A", "#F5B841", "#1EDD88", "#0D6EFD", "#FCE9E2", "#C94E2B"]

    const pieces = Array.from({ length: 160 }, () => {
      const angle = Math.random() * Math.PI * 2
      const speed = 6 + Math.random() * 10
      return {
        x: ox, y: oy,
        vx: Math.cos(angle) * speed,
        vy: Math.sin(angle) * speed - 6,
        w: 6 + Math.random() * 6,
        h: 8 + Math.random() * 8,
        rot: Math.random() * Math.PI,
        vr: (Math.random() - 0.5) * 0.4,
        color: colors[Math.floor(Math.random() * colors.length)],
        life: 0
      }
    })

    const started = performance.now()
    const tick = (now) => {
      const t = now - started
      ctx.clearRect(0, 0, W, H)
      pieces.forEach((p) => {
        p.vy += 0.35
        p.vx *= 0.985
        p.x += p.vx
        p.y += p.vy
        p.rot += p.vr
        ctx.save()
        ctx.globalAlpha = Math.max(0, 1 - t / 2800)
        ctx.translate(p.x, p.y)
        ctx.rotate(p.rot)
        ctx.fillStyle = p.color
        ctx.fillRect(-p.w / 2, -p.h / 2, p.w, p.h * Math.abs(Math.cos(p.rot * 2)))
        ctx.restore()
      })
      if (t < 2800) {
        this.confettiFrame = requestAnimationFrame(tick)
      } else {
        canvas.remove()
        this.confettiCanvas = null
      }
    }
    this.confettiFrame = requestAnimationFrame(tick)
  }
}
