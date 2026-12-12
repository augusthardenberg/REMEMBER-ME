import { Controller } from "@hotwired/stimulus"

// Daily reminder card on the profile: an on/off switch for web push. Turning it on registers the
// service worker, subscribes this browser and saves the subscription in Rails; turning it off
// unsubscribes the browser and deletes it (PushSubscriptionsController).
export default class extends Controller {
  static targets = ["status", "switch"]
  static values = { vapidPublicKey: String }

  static messages = {
    off: "Get a ring at 11:00 if you haven't spun yet",
    on: "We'll ring you at 11:00 if you haven't spun yet",
    turningOn: "Turning on…",
    turningOff: "Turning off…",
    denied: "Notifications are blocked. Allow them in your browser settings",
    ios: "On iPhone: tap Share → Add to Home Screen, then open Remember Me from there",
    unsupported: "Not available in this browser",
    error: "Something went wrong. Please try again"
  }

  connect() {
    this.#init().catch(() => this.#show("error"))
  }

  toggle() {
    const turnOn = !this.#isOn
    this.switchTarget.disabled = true
    this.#show(turnOn ? "turningOn" : "turningOff", { on: turnOn })
    const change = turnOn ? this.#subscribe() : this.#unsubscribe()
    change
      .catch(() => this.#show("error", { on: !turnOn }))
      .finally(() => { this.switchTarget.disabled = false })
  }

  async #init() {
    if (!("serviceWorker" in navigator) || !("PushManager" in window)) {
      // iOS only exposes the Push API to web apps opened from the Home Screen
      const isIOS = /iPad|iPhone|iPod/.test(navigator.userAgent) ||
        (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1)
      const isStandalone = navigator.standalone || matchMedia("(display-mode: standalone)").matches
      return this.#show(isIOS && !isStandalone ? "ios" : "unsupported", { switch: false })
    }

    this.registration = await navigator.serviceWorker.register("/service-worker")
    if (Notification.permission === "denied") return this.#show("denied", { switch: false })

    const existing = await this.registration.pushManager.getSubscription()
    if (existing) await this.#request("POST", existing) // keeps the server copy linked to whoever is signed in
    this.#show(existing ? "on" : "off", { on: !!existing })
  }

  async #subscribe() {
    const permission = await Notification.requestPermission()
    if (permission === "denied") return this.#show("denied", { switch: false })
    if (permission !== "granted") return this.#show("off")

    const subscription = await this.registration.pushManager.subscribe({
      userVisibleOnly: true,
      applicationServerKey: this.#urlBase64ToUint8Array(this.vapidPublicKeyValue)
    })
    await this.#request("POST", subscription)
    this.#show("on", { on: true })
  }

  async #unsubscribe() {
    const subscription = await this.registration.pushManager.getSubscription()
    if (subscription) {
      await this.#request("DELETE", subscription)
      await subscription.unsubscribe()
    }
    this.#show("off")
  }

  // Save (POST) or delete (DELETE) the browser's subscription (endpoint + keys) in Rails
  async #request(method, subscription) {
    const response = await fetch("/push_subscriptions", {
      method,
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token": document.querySelector("meta[name=csrf-token]").content
      },
      body: JSON.stringify(subscription)
    })
    if (!response.ok) throw new Error(`${method} /push_subscriptions failed (${response.status})`)
  }

  get #isOn() {
    return this.switchTarget.getAttribute("aria-checked") === "true"
  }

  #show(state, { on = false, switch: visible = true } = {}) {
    this.statusTarget.textContent = this.constructor.messages[state]
    this.switchTarget.setAttribute("aria-checked", on)
    this.switchTarget.hidden = !visible
  }

  #urlBase64ToUint8Array(base64) {
    const padded = (base64 + "=".repeat((4 - base64.length % 4) % 4)).replace(/-/g, "+").replace(/_/g, "/")
    return Uint8Array.from(atob(padded), (c) => c.charCodeAt(0))
  }
}
