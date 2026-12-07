import { Controller } from "@hotwired/stimulus"

// Adds many box photos at once, from a folder or a selection of files. Each file is
// matched to a photo slot by its name without the extension ("Front.TIF" is front,
// "inner-left.jpg" is inner_left) and handed to that slot's face-upload drop zone,
// which previews and checks it. Anything that doesn't match is listed and skipped.
// Once the form is saved, each matched file's row shows its direct upload progress.
const IGNORED = /^(\.|thumbs\.db$|desktop\.ini$)/i

export default class extends Controller {
  static targets = [ "report", "save" ]
  static values = { faces: String }

  connect() {
    this.rows = new Map()
    this.form = this.element.closest("form")
    if (!this.form) return

    this.form.addEventListener("direct-uploads:start", this.#queueUploads)
    this.form.addEventListener("direct-upload:start", this.#startUpload)
    this.form.addEventListener("direct-upload:progress", this.#showProgress)
    this.form.addEventListener("direct-upload:error", this.#failUpload)
    this.form.addEventListener("direct-upload:end", this.#finishUpload)
  }

  disconnect() {
    if (!this.form) return

    this.form.removeEventListener("direct-uploads:start", this.#queueUploads)
    this.form.removeEventListener("direct-upload:start", this.#startUpload)
    this.form.removeEventListener("direct-upload:progress", this.#showProgress)
    this.form.removeEventListener("direct-upload:error", this.#failUpload)
    this.form.removeEventListener("direct-upload:end", this.#finishUpload)
  }

  pick(event) {
    this.#place(Array.from(event.target.files))
    event.target.value = ""
  }

  dragOver(event) {
    event.preventDefault()
    this.element.classList.add("bulk-face-upload--dragging")
  }

  dragLeave() {
    this.element.classList.remove("bulk-face-upload--dragging")
  }

  async drop(event) {
    event.preventDefault()
    this.dragLeave()

    const entries = Array.from(event.dataTransfer.items || [])
      .map(item => item.webkitGetAsEntry?.())
      .filter(Boolean)
    const files = entries.length ? await filesIn(entries) : Array.from(event.dataTransfer.files)
    this.#place(files)
  }

  #place(files) {
    const faces = this.facesValue.split(",")
    const placed = new Map()
    const skipped = []

    files
      .filter(file => !IGNORED.test(file.name))
      .sort((a, b) => a.name.localeCompare(b.name))
      .forEach(file => {
        const face = faceFor(file.name)
        if (!faces.includes(face)) {
          skipped.push([ file.name, "its name isn't one of the photos" ])
        } else if (placed.has(face)) {
          // Two files for one photo: keep the TIFF master if there is one, else the first.
          const [ kept, dropped ] = isTiff(file) && !isTiff(placed.get(face)) ? [ file, placed.get(face) ] : [ placed.get(face), file ]
          placed.set(face, kept)
          skipped.push([ dropped.name, `${kept.name} is used for the ${label(face)} instead` ])
        } else {
          placed.set(face, file)
        }
      })

    const added = []
    faces.filter(face => placed.has(face)).forEach(face => {
      const file = placed.get(face)
      const problem = this.#hand(face, file)
      if (problem) skipped.push([ file.name, problem ])
      else added.push([ file, face ])
    })

    this.#report(files.length, added, skipped)
  }

  // Puts the file in the slot's own file field and lets its controller preview and
  // check it. That controller empties the field when it turns the file down.
  #hand(face, file) {
    const input = this.element.closest("form")?.querySelector(`[data-face="${face}"] input[type=file]`)
    if (!input) return "there's no place for it on this page"

    const transfer = new DataTransfer()
    transfer.items.add(file)
    input.files = transfer.files
    input.dispatchEvent(new Event("change", { bubbles: true }))

    if (input.files.length) return null
    const problem = input.closest("[data-face]").querySelector(".face-upload__error")?.textContent || ""
    return problem
      .replace(/^Choose a file smaller than (.*)\.$/, "it's bigger than $1")
      .replace(/^Choose an? (.*)\.$/, "it isn't a $1") || "it couldn't be used"
  }

  #report(total, added, skipped) {
    const report = this.reportTarget
    report.replaceChildren()
    report.hidden = false
    this.rows.clear()

    const summary = document.createElement("p")
    summary.className = "bulk-face-upload__summary"
    summary.textContent = total === 0
      ? "That folder has no files in it."
      : `${count(added.length, "photo")} added${skipped.length ? `, ${count(skipped.length, "file")} skipped` : ""}.` +
        (added.length ? " Press Save to upload them." : "")
    report.append(summary)

    if (added.length) {
      const ul = document.createElement("ul")
      ul.className = "bulk-face-upload__added"
      added.forEach(([ file, face ]) => ul.append(this.#row(file, face)))
      report.append(ul)
    }
    if (skipped.length) report.append(list("bulk-face-upload__skipped", skipped.map(([ name, reason ]) => `${name}: ${reason}`)))

    this.element.classList.toggle("bulk-face-upload--pending", added.length > 0)
  }

  // One matched file: its name and photo, a progress bar and a short status.
  #row(file, face) {
    const li = document.createElement("li")
    li.className = "bulk-face-upload__row"

    const name = document.createElement("span")
    name.className = "bulk-face-upload__mapping"
    name.textContent = `${file.name} → ${label(face)}`

    const progress = document.createElement("progress")
    progress.className = "bulk-face-upload__progress"
    progress.max = 100
    progress.value = 0
    progress.setAttribute("aria-label", `Upload of ${file.name}`)

    const status = document.createElement("span")
    status.className = "bulk-face-upload__status"
    status.textContent = "Ready"

    li.append(name, progress, status)
    this.rows.set(face, { file, li, progress, status })
    return li
  }

  // The row for an upload event, as long as that slot still holds the file this list put
  // there (it's left alone if the photo was swapped by hand afterwards).
  #rowFor(event) {
    const face = event.target.closest?.("[data-face]")?.dataset.face
    const row = this.rows.get(face)
    if (!row) return null
    const file = event.detail?.file || event.target.files?.[0]
    return file === row.file ? row : null
  }

  #setRow(row, state, text, value) {
    row.li.dataset.state = state
    row.status.textContent = text
    if (value !== undefined) row.progress.value = value
  }

  #queueUploads = () => {
    this.rows.forEach((row, face) => {
      const input = this.form.querySelector(`[data-face="${face}"] input[type=file]`)
      if (input?.files[0] === row.file) this.#setRow(row, "waiting", "Waiting", 0)
      else this.#setRow(row, "replaced", "Replaced by hand", 0)
    })
    if (!this.rows.size) return
    if (this.hasSaveTarget) this.saveTarget.textContent = "Saving…"
    const summary = this.reportTarget.querySelector(".bulk-face-upload__summary")
    if (summary) summary.textContent = `Uploading ${count(this.rows.size, "photo")}. Keep this page open until it's saved.`
  }

  #startUpload = (event) => {
    const row = this.#rowFor(event)
    if (row) this.#setRow(row, "uploading", "0%", 0)
  }

  // Active Storage keeps sending made-up progress for a moment after an upload ends,
  // so a finished row stays finished.
  #showProgress = (event) => {
    const row = this.#rowFor(event)
    if (!row || [ "done", "failed" ].includes(row.li.dataset.state)) return
    const percent = Math.floor(event.detail.progress)
    this.#setRow(row, "uploading", `${percent}%`, percent)
  }

  #failUpload = (event) => {
    const row = this.#rowFor(event)
    if (row) this.#setRow(row, "failed", "Failed")
    if (this.hasSaveTarget) this.saveTarget.textContent = "Save"
  }

  #finishUpload = (event) => {
    const row = this.#rowFor(event)
    if (row && row.li.dataset.state !== "failed") this.#setRow(row, "done", "Uploaded", 100)
  }
}

function faceFor(filename) {
  const base = filename.split("/").pop()
  const dot = base.lastIndexOf(".")
  return (dot > 0 ? base.slice(0, dot) : base).trim().toLowerCase().replace(/[\s-]+/g, "_")
}

function isTiff(file) {
  return /\.tiff?$/i.test(file.name) || file.type === "image/tiff"
}

function label(face) {
  return { left: "left side", right: "right side" }[face] || face.replace("_", " ")
}

function count(n, noun) {
  return `${n} ${noun}${n === 1 ? "" : "s"}`
}

function list(className, items) {
  const ul = document.createElement("ul")
  ul.className = className
  items.forEach(text => {
    const li = document.createElement("li")
    li.textContent = text
    ul.append(li)
  })
  return ul
}

// Every file in the dropped files and folders, however deep.
async function filesIn(entries) {
  const files = []
  for (const entry of entries) {
    if (entry.isFile) {
      files.push(await new Promise((resolve, reject) => entry.file(resolve, reject)))
    } else if (entry.isDirectory) {
      files.push(...await filesIn(await childrenOf(entry)))
    }
  }
  return files
}

// readEntries hands back a directory's children a batch at a time.
async function childrenOf(directory) {
  const reader = directory.createReader()
  const children = []
  let batch
  do {
    batch = await new Promise((resolve, reject) => reader.readEntries(resolve, reject))
    children.push(...batch)
  } while (batch.length)
  return children
}
