// Remembers on the server what the user revealed on a challenge ("name" or "all"),
// so coming back to the page doesn't ask them to reveal it again
export function saveDiscovery(url, step) {
  if (!url) return
  const token = document.querySelector("meta[name=csrf-token]")?.content
  fetch(url, {
    method: "PATCH",
    headers: { "Content-Type": "application/json", "X-CSRF-Token": token, Accept: "application/json" },
    body: JSON.stringify({ step }),
    credentials: "same-origin",
    keepalive: true // still sent if the user taps the CTA straight away
  }).catch(() => {})
}
