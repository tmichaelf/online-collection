import { Controller } from "@hotwired/stimulus"

// Marks the section being read in an "On this page" nav (SectionNavComponent) with
// aria-current, and hides links to sections that aren't on the page. On phones, where the
// links scroll sideways in a strip, it keeps the marked link in view.
export default class extends Controller {
  static targets = [ "list", "link" ]

  connect() {
    this.linkTargets.forEach((link) => {
      if (!this.#sectionFor(link)) link.closest("li").hidden = true
    })
    this.update = this.update.bind(this)
    this.frame = null
    this.queue = () => { this.frame ||= requestAnimationFrame(this.update) }
    window.addEventListener("scroll", this.queue, { passive: true })
    window.addEventListener("resize", this.queue, { passive: true })
    this.forget = this.forget.bind(this)
    this.userScrollEvents.forEach((type) => window.addEventListener(type, this.forget, { passive: true }))
    this.update()
  }

  disconnect() {
    window.removeEventListener("scroll", this.queue)
    window.removeEventListener("resize", this.queue)
    this.userScrollEvents.forEach((type) => window.removeEventListener(type, this.forget))
    cancelAnimationFrame(this.frame)
  }

  // Remembers the link last followed until the reader scrolls on their own, so the section
  // asked for stays marked even when it's short enough for the next one to pass the line
  // too, sits beside another, or is too near the bottom of the page to reach the line.
  follow(event) {
    this.followed = event.currentTarget
    this.queue()
  }

  forget() {
    this.followed = null
  }

  // The current section is the one whose top most recently scrolled past a line a third of
  // the way down the screen, or the last one once the page is scrolled to the bottom.
  update() {
    this.frame = null
    const links = this.#visibleLinks
    if (links.length === 0) return

    const atBottom = window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 2
    if (atBottom) return this.#mark(this.followed || links[links.length - 1])

    const line = Math.min(window.innerHeight / 3, 240)
    const tops = links.map((link) => Math.round(this.#sectionFor(link).getBoundingClientRect().top))
    const passed = tops.filter((top) => top <= line)
    if (passed.length === 0) return this.#mark(links[0])

    const followedTop = this.followed ? tops[links.indexOf(this.followed)] : Infinity
    if (followedTop <= line) return this.#mark(this.followed)

    const highest = Math.max(...passed)
    this.#mark(links[tops.indexOf(highest)])
  }

  #mark(current) {
    this.linkTargets.forEach((link) => {
      if (link === current) link.setAttribute("aria-current", "location")
      else link.removeAttribute("aria-current")
    })
    this.#reveal(current)
  }

  // Scrolls the phone strip sideways, never the page, so the marked link stays in view.
  #reveal(link) {
    const list = this.listTarget
    if (list.scrollWidth <= list.clientWidth || link === this.revealed) return

    this.revealed = link
    const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    list.scrollTo({ left: link.offsetLeft - list.offsetLeft - 16, behavior: reduce ? "auto" : "smooth" })
  }

  get userScrollEvents() {
    return [ "wheel", "touchmove", "keydown" ]
  }

  #sectionFor(link) {
    return document.getElementById(decodeURIComponent(link.hash.slice(1)))
  }

  get #visibleLinks() {
    return this.linkTargets.filter((link) => !link.closest("li").hidden)
  }
}
