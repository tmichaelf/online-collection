import { Controller } from "@hotwired/stimulus"

// The admin dashboard's title search: submits the form into its results frame as you type,
// and lets the arrow keys move between the input and the matching titles.
export default class extends Controller {
  static targets = [ "input", "results" ]
  static values = { delay: { type: Number, default: 200 } }

  disconnect() {
    clearTimeout(this.timeout)
  }

  search() {
    clearTimeout(this.timeout)

    if (this.inputTarget.value.trim() === "") {
      this.resultsTarget.replaceChildren()
      return
    }

    this.timeout = setTimeout(() => this.element.requestSubmit(), this.delayValue)
  }

  // Enter searches straight away, so a search still waiting to go out isn't needed.
  cancelPending() {
    clearTimeout(this.timeout)
  }

  navigate(event) {
    const links = this.#links
    const index = links.indexOf(document.activeElement)

    switch (event.key) {
      case "ArrowDown":
        if (links.length === 0) return
        event.preventDefault()
        this.open()
        links[Math.min(index + 1, links.length - 1)].focus()
        break
      case "ArrowUp":
        if (index === -1) return
        event.preventDefault()
        index === 0 ? this.inputTarget.focus() : links[index - 1].focus()
        break
      case "Escape":
        if (this.resultsTarget.hidden) return
        event.preventDefault()
        this.inputTarget.focus()
        this.close()
        break
    }
  }

  // A search that comes back after the box was cleared is out of date.
  loaded() {
    this.inputTarget.value.trim() === "" ? this.resultsTarget.replaceChildren() : this.open()
  }

  open() {
    this.resultsTarget.hidden = false
  }

  close() {
    this.resultsTarget.hidden = true
  }

  closeOnBlur(event) {
    if (!this.element.contains(event.relatedTarget)) this.close()
  }

  get #links() {
    return [ ...this.resultsTarget.querySelectorAll("a[href]") ]
  }
}
