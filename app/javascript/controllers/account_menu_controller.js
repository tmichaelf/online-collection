import { Controller } from "@hotwired/stimulus"

// Closes the header's account <details> menu on Escape (handing focus back to its toggle),
// on a click outside it and when keyboard focus moves past its last item.
export default class extends Controller {
  static targets = [ "toggle" ]

  closeOnEscape(event) {
    if (event.key !== "Escape" || !this.element.open) return

    event.preventDefault() // so the site menu around it stays open on phones
    this.element.open = false
    this.toggleTarget.focus()
  }

  closeOnFocusOut(event) {
    if (event.relatedTarget && !this.element.contains(event.relatedTarget)) this.element.open = false
  }

  closeOnClickOutside(event) {
    if (!this.element.contains(event.target)) this.element.open = false
  }
}
