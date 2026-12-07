// Replaces the browser's confirm() for every `data-turbo-confirm` with an in-app bottom sheet.
// Optional on the button or form: data-turbo-confirm-button="Remove" (label of the confirm button).
import { Turbo } from "@hotwired/turbo-rails"

function buildDialog() {
  const dialog = document.createElement("dialog")
  dialog.className = "rm-confirm"
  dialog.innerHTML = `
    <div class="rm-confirm__sheet">
      <span class="rm-confirm__icon" aria-hidden="true"><i class="fa-solid fa-heart-crack"></i></span>
      <p class="rm-confirm__message"></p>
      <div class="rm-confirm__actions">
        <button type="button" class="rm-confirm__btn" value="cancel">Cancel</button>
        <button type="button" class="rm-confirm__btn is-danger" value="confirm"></button>
      </div>
    </div>`
  document.body.append(dialog)
  return dialog
}

Turbo.config.forms.confirm = (message, form, submitter) => {
  // Turbo replaces <body> on each visit, so build the dialog again when it's gone
  const dialog = document.querySelector("dialog.rm-confirm") || buildDialog()
  const label = submitter?.dataset.turboConfirmButton || form.dataset.turboConfirmButton || "Confirm"
  dialog.querySelector(".rm-confirm__message").textContent = message
  dialog.querySelector(".is-danger").textContent = label
  dialog.returnValue = ""
  dialog.showModal()

  return new Promise((resolve) => {
    const onClick = (event) => {
      const button = event.target.closest("button")
      if (button) dialog.close(button.value)
      else if (event.target === dialog) dialog.close("cancel") // tap on the backdrop
    }
    dialog.addEventListener("click", onClick)
    dialog.addEventListener("close", () => {
      dialog.removeEventListener("click", onClick)
      resolve(dialog.returnValue === "confirm")
    }, { once: true })
  })
}
