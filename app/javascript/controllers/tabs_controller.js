import { Controller } from "@hotwired/stimulus"

// Accessible tabs whose panels are addressable by URL fragment (#details, #box-photos).
// The first tab (or the panel named by data-tabs-default-value) shows unless the URL names
// another; arrow, Home and End keys move between tabs.
export default class extends Controller {
  static targets = [ "tab", "panel" ]
  static values = { default: String }

  connect() {
    this.showFromHash()
  }

  show(event) {
    event.preventDefault()
    const id = event.currentTarget.getAttribute("aria-controls")
    this.#select(id)
    history.replaceState(history.state, "", id === this.#defaultId ? location.pathname + location.search : `#${id}`)
  }

  // A jump to some other part of the page (#section-scan-record) leaves the tabs as they are.
  showFromHash(event) {
    const id = location.hash.slice(1)
    if (event && id && !this.#panelIds.includes(id)) return

    this.#select(this.#panelIds.includes(id) ? id : this.#defaultId)
  }

  navigate(event) {
    const index = this.tabTargets.indexOf(event.currentTarget)
    const last = this.tabTargets.length - 1
    const next = { ArrowRight: index + 1, ArrowLeft: index - 1, Home: 0, End: last }[event.key]
    if (next === undefined) return

    event.preventDefault()
    const tab = this.tabTargets[(next + last + 1) % (last + 1)]
    tab.focus()
    tab.click()
  }

  #select(id) {
    if (this.tabTargets.length < 2) return

    this.tabTargets.forEach((tab) => {
      const selected = tab.getAttribute("aria-controls") === id
      tab.setAttribute("aria-selected", selected)
      tab.tabIndex = selected ? 0 : -1
    })
    this.panelTargets.forEach((panel) => panel.hidden = panel.id !== id)
  }

  get #panelIds() {
    return this.panelTargets.map((panel) => panel.id)
  }

  get #defaultId() {
    return this.#panelIds.includes(this.defaultValue) ? this.defaultValue : this.#panelIds[0]
  }
}
