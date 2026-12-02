// Small burst of square, pixel-style sparks from the centre of an element.
// Shared by streak_controller.js and badge_toast_controller.js.
// Returns a function that stops the burst early (call it in disconnect()).
export function pixelBurst(element, { count = 36, colors = ["#E2603A", "#F2B33D", "#FFD9C9", "#C94E2B"], speed = 5, duration = 1200 } = {}) {
  const canvas = document.createElement("canvas")
  canvas.className = "rm-confetti"
  canvas.setAttribute("aria-hidden", "true")
  document.body.appendChild(canvas)

  const dpr = window.devicePixelRatio || 1
  const W = window.innerWidth, H = window.innerHeight
  canvas.width = W * dpr
  canvas.height = H * dpr
  const ctx = canvas.getContext("2d")
  ctx.scale(dpr, dpr)

  const rect = element.getBoundingClientRect()
  const ox = rect.left + rect.width / 2
  const oy = rect.top + rect.height / 2

  const sparks = Array.from({ length: count }, () => {
    const angle = Math.random() * Math.PI * 2
    const v = 2 + Math.random() * speed
    return {
      x: ox, y: oy,
      vx: Math.cos(angle) * v,
      vy: Math.sin(angle) * v - 3,
      size: [4, 6, 8][Math.floor(Math.random() * 3)],
      color: colors[Math.floor(Math.random() * colors.length)]
    }
  })

  let frame
  const started = performance.now()
  const tick = (now) => {
    const t = now - started
    ctx.clearRect(0, 0, W, H)
    ctx.globalAlpha = Math.max(0, 1 - t / duration)
    sparks.forEach((s) => {
      s.vy += 0.18
      s.x += s.vx
      s.y += s.vy
      ctx.fillStyle = s.color
      // Snap to a 2px grid so the squares stay crisp and pixel-like
      ctx.fillRect(Math.round(s.x / 2) * 2, Math.round(s.y / 2) * 2, s.size, s.size)
    })
    if (t < duration) frame = requestAnimationFrame(tick)
    else canvas.remove()
  }
  frame = requestAnimationFrame(tick)

  return () => {
    cancelAnimationFrame(frame)
    canvas.remove()
  }
}
