import { Controller } from "@hotwired/stimulus"

// The live search on the admin Find on PriceCharting page. Typing searches after a pause (each
// new search costs a Scrappa credit, so it waits a little longer than the title search), and a
// suggested query button fills the box and searches straight away. The form targets the results
// Turbo Frame, which Turbo marks aria-busy while a search is out.
export default class extends Controller {
  static targets = [ "input" ]
  static values = { delay: { type: Number, default: 450 }, minimum: { type: Number, default: 2 } }

  disconnect() {
    clearTimeout(this.timeout)
  }

  search() {
    clearTimeout(this.timeout)
    const query = this.inputTarget.value.trim()
    if (query.length < this.minimumValue || query === this.lastQuery) return

    this.timeout = setTimeout(() => this.#submit(), this.delayValue)
  }

  use(event) {
    this.inputTarget.value = event.currentTarget.dataset.query
    this.#submit()
  }

  cancelPending() {
    clearTimeout(this.timeout)
    this.lastQuery = this.inputTarget.value.trim()
  }

  #submit() {
    clearTimeout(this.timeout)
    this.element.requestSubmit()
  }
}
