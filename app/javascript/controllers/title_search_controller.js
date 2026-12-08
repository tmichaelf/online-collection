import { Controller } from "@hotwired/stimulus"

// A title search that shows matching titles beneath the box as you type, and lets the arrow
// keys move between the input and the matches. On the admin dashboard the controller sits on
// the search form and submits it into the results frame. On the title index it sits around the
// search box of the filters form, and with a url value it points the results frame at that url
// with the form's fields instead, so the form itself keeps filtering the shelves on Enter.
export default class extends Controller {
  static targets = [ "input", "results" ]
  static values = { delay: { type: Number, default: 200 }, url: String }

  disconnect() {
    clearTimeout(this.timeout)
  }

  search() {
    clearTimeout(this.timeout)
    this.dismissed = false

    if (this.inputTarget.value.trim() === "") {
      this.#clear()
      return
    }

    this.timeout = setTimeout(() => this.#load(), this.delayValue)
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
      case "Enter":
        // On the title index Enter filters the shelves, so the suggestions make way for them.
        if (this.hasUrlValue && event.target === this.inputTarget) {
          this.cancelPending()
          this.dismissed = true
          this.close()
        }
        break
    }
  }

  // A search that comes back after the box was cleared is out of date, and one that comes
  // back after Enter sent the search to the shelves would cover them.
  loaded() {
    if (this.inputTarget.value.trim() === "") return this.#clear()
    if (!this.dismissed) this.open()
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

  #load() {
    if (!this.hasUrlValue) return this.element.requestSubmit()

    const params = new URLSearchParams()
    for (const [ name, value ] of new FormData(this.inputTarget.form)) {
      if (value !== "") params.append(name, value)
    }
    this.resultsTarget.src = `${this.urlValue}?${params}`
  }

  #clear() {
    if (this.hasUrlValue) this.resultsTarget.removeAttribute("src")
    this.resultsTarget.replaceChildren()
  }

  get #links() {
    return [ ...this.resultsTarget.querySelectorAll("a[href]") ]
  }
}
