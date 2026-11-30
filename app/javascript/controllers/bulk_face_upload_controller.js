import { Controller } from "@hotwired/stimulus"

// Adds many box photos at once, from a folder or a selection of files. Each file is
// matched to a photo slot by its name without the extension ("Front.TIF" is front,
// "inner-left.jpg" is inner_left) and handed to that slot's face-upload drop zone,
// which previews and checks it. Anything that doesn't match is listed and skipped.
const IGNORED = /^(\.|thumbs\.db$|desktop\.ini$)/i

export default class extends Controller {
  static targets = [ "report" ]
  static values = { faces: String }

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
      else added.push([ file.name, face ])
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

    const summary = document.createElement("p")
    summary.className = "bulk-face-upload__summary"
    summary.textContent = total === 0
      ? "That folder has no files in it."
      : `${count(added.length, "photo")} added${skipped.length ? `, ${count(skipped.length, "file")} skipped` : ""}.` +
        (added.length ? " Save the title to upload them." : "")
    report.append(summary)

    if (added.length) report.append(list("bulk-face-upload__added", added.map(([ name, face ]) => `${name} → ${label(face)}`)))
    if (skipped.length) report.append(list("bulk-face-upload__skipped", skipped.map(([ name, reason ]) => `${name}: ${reason}`)))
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
