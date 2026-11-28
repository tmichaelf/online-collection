import { Controller } from "@hotwired/stimulus"

// Typeahead on the title name: searches game databases as you type and, when you
// pick a game, fills in the rest of the title form from its details.
export default class extends Controller {
  static targets = [ "input", "results", "status", "option" ]
  static values = { url: String, delay: { type: Number, default: 250 }, minLength: { type: Number, default: 2 } }

  disconnect() {
    clearTimeout(this.timeout)
    this.#abort()
  }

  search() {
    clearTimeout(this.timeout)
    const query = this.inputTarget.value.trim()

    if (query.length < this.minLengthValue) {
      this.#abort()
      this.close()
      return
    }

    this.timeout = setTimeout(() => this.#fetchMatches(query), this.delayValue)
  }

  navigate(event) {
    if (this.resultsTarget.hidden) return

    switch (event.key) {
      case "ArrowDown":
        event.preventDefault()
        this.#move(1)
        break
      case "ArrowUp":
        event.preventDefault()
        this.#move(-1)
        break
      case "Enter":
        if (this.#activeOption) {
          event.preventDefault()
          this.#choose(this.#activeOption)
        }
        break
      case "Escape":
        event.preventDefault()
        this.close()
        break
    }
  }

  // Stops a click on an option from blurring the input, which would close the list first.
  keepFocus(event) {
    event.preventDefault()
  }

  pick(event) {
    this.#choose(event.currentTarget)
  }

  closeOnBlur(event) {
    if (!this.element.contains(event.relatedTarget)) this.close()
  }

  close() {
    this.resultsTarget.hidden = true
    this.inputTarget.setAttribute("aria-expanded", "false")
    this.inputTarget.removeAttribute("aria-activedescendant")
  }

  async #fetchMatches(query) {
    this.#abort()
    this.request = new AbortController()

    const url = new URL(this.urlValue, window.location.href)
    url.searchParams.set("q", query)

    this.element.classList.add("title-lookup--busy")
    try {
      const response = await fetch(url, { headers: { Accept: "text/html" }, signal: this.request.signal })
      if (!response.ok) throw new Error(`Search failed with ${response.status}`)

      this.resultsTarget.innerHTML = await response.text()
      this.#open()
      const count = this.optionTargets.length
      this.#announce(count ? `${count} ${count === 1 ? "game" : "games"} found. Use the arrow keys to choose one.` : "")
    } catch (error) {
      if (error.name !== "AbortError") this.#announce("Couldn't search the game databases. You can still fill in the details by hand.")
    } finally {
      this.element.classList.remove("title-lookup--busy")
    }
  }

  async #choose(option) {
    this.#abort()
    clearTimeout(this.timeout)
    this.close()
    this.inputTarget.value = option.dataset.name
    this.#announce(`Filling in ${option.dataset.name}…`)

    try {
      const response = await fetch(option.dataset.url, { headers: { Accept: "application/json" } })
      const details = await response.json()
      if (!response.ok) throw new Error(details.error)

      const filled = this.#fill(details.attributes)
      this.#announce(`Filled in ${filled} ${filled === 1 ? "field" : "fields"} from ${details.source}. Check them before saving.`, details.url)
    } catch (error) {
      this.#announce(error.message || "Couldn't load that game's details. You can still fill them in by hand.")
    }
  }

  #fill(attributes) {
    const fields = this.inputTarget.form.elements
    let filled = 0

    for (const [ name, value ] of Object.entries(attributes)) {
      const field = fields.namedItem(`title[${name}]`)
      if (!field) continue

      field.value = value
      filled++
      const wrapper = field.closest(".field")
      wrapper?.classList.remove("field--autofilled")
      void wrapper?.offsetWidth // restarts the highlight if it is still showing
      wrapper?.classList.add("field--autofilled")
    }

    return filled
  }

  #open() {
    this.resultsTarget.hidden = false
    this.inputTarget.setAttribute("aria-expanded", "true")
    this.#activate(null)
  }

  #move(step) {
    const options = this.optionTargets
    if (options.length === 0) return

    const index = options.indexOf(this.#activeOption)
    const next = index === -1 ? (step > 0 ? 0 : options.length - 1) : (index + step + options.length) % options.length
    this.#activate(options[next])
  }

  #activate(option) {
    this.optionTargets.forEach((candidate) => candidate.setAttribute("aria-selected", candidate === option))

    if (option) {
      this.inputTarget.setAttribute("aria-activedescendant", option.id)
      option.scrollIntoView({ block: "nearest" })
    } else {
      this.inputTarget.removeAttribute("aria-activedescendant")
    }
  }

  get #activeOption() {
    return this.optionTargets.find((option) => option.getAttribute("aria-selected") === "true")
  }

  #announce(message, link) {
    this.statusTarget.replaceChildren(message)

    if (link) {
      const anchor = document.createElement("a")
      anchor.href = link
      anchor.target = "_blank"
      anchor.rel = "noopener"
      anchor.textContent = "View source"
      this.statusTarget.append(" ", anchor)
    }
  }

  #abort() {
    this.request?.abort()
    this.request = null
  }
}
