import { Controller } from "@hotwired/stimulus"

// Opens and closes something kept folded away on small screens: the site menu, the title
// filters, the admin list filters. The toggle's aria-expanded is the only state, and each
// component's stylesheet hides what follows a toggle that reads "false", on narrow screens only.
export default class extends Controller {
  static targets = [ "toggle" ]

  toggle() {
    this.#expand(this.toggleTarget.getAttribute("aria-expanded") !== "true")
  }

  close() {
    this.#expand(false)
  }

  closeOnEscape(event) {
    if (event.key !== "Escape" || event.defaultPrevented || this.toggleTarget.getAttribute("aria-expanded") !== "true") return

    this.close()
    this.toggleTarget.focus()
  }

  #expand(expanded) {
    this.toggleTarget.setAttribute("aria-expanded", String(expanded))
  }
}
