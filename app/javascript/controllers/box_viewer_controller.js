import { Controller } from "@hotwired/stimulus"

const VIEW_DIRECTIONS = {
  front:  [ 0, 0, 1 ],
  back:   [ 0, 0, -1 ],
  left:   [ -1, 0, 0 ],
  right:  [ 1, 0, 0 ],
  top:    [ 0, 1, 0.0001 ],
  bottom: [ 0, -1, 0.0001 ]
}

// The default three-quarter view: mostly front, a little of the right side and top.
const HOME_DIRECTION = [ 0.45, 0.25, 1 ]

// BoxGeometry orders its faces +x, -x, +y, -y, +z, -z.
const FACE_ORDER = [ "right", "left", "top", "bottom", "front", "back" ]

// The inside of an opening front cover: the back of the cover, and the panel it reveals.
// A side cover opens like a book from the left edge; an up cover lifts from the top edge.
const COVER_FACES = {
  side: [ "inner_left", "inner_right" ],
  up:   [ "inner_top", "inner_bottom" ]
}

const BLANK_FACE_COLOR = 0x1c2733

// A cool backlight that gives the box the archive's holographic edge without tinting the photos head-on.
const RIM_LIGHT_COLOR = 0x7cc4ff

// How wide the camera sees, in degrees.
const FIELD_OF_VIEW = 35

// How close the camera gets, relative to the home view, before the sharper photos are fetched.
const DETAIL_ZOOM = 0.75

// How far an arrow key strafes, as a share of the camera's distance, so steps stay fine when zoomed in.
const STRAFE_STEP = 0.06

// How far past the box's edges the view can drift, as a share of its size, so the box can't be lost off screen.
const STRAFE_MARGIN = 0.1

// The front cover is a thin board hinged on the box's front left or top edge. Open, it lies
// almost flat to the left or above, a little short of 180 degrees, so it still reads as a cover.
const COVER_THICKNESS = 0.008
const COVER_OPEN_ANGLE = Math.PI * 0.94
const COVER_DURATION = 900

// The cover's cut edges are plain card.
const COVER_EDGE_COLOR = 0xe2dccf

// Where the camera sits to look at an open side cover, centred on the hinge so both panels fit.
const OPEN_COVER_DIRECTION = [ 0, 0.18, 1 ]
const OPEN_COVER_DISTANCE = 1.15

// A lifted cover stands twice the box's height, so the camera backs off until both panels fit,
// looking on from a little to the right so it still reads as a box.
const OPEN_UP_COVER_DIRECTION = [ 0.22, 0, 1 ]
const OPEN_UP_COVER_MARGIN = 1.3

// Fills the window with the viewer in browsers without full screen for page elements.
const EXPANDED_CLASS = "box-viewer--expanded"

const STRAFE_KEYS = {
  ArrowLeft:  [ -1, 0 ],
  ArrowRight: [ 1, 0 ],
  ArrowUp:    [ 0, 1 ],
  ArrowDown:  [ 0, -1 ]
}

// Renders a title's box in 3D with three.js. Three is only loaded on pages that have a viewer.
// It starts with quick-loading photos and swaps in the large detail scans once someone
// zooms in or goes full screen, so a casual look doesn't download every full-size face.
//
// Strafing slides the camera sideways or up and down without turning it, so a zoomed-in
// view can travel across a face. The Strafe button makes a plain drag strafe; right-drag,
// shift-drag, a two-finger drag and the arrow keys strafe at any time.
//
// A box with photos of the inside of its front cover gets a separate cover board carrying
// the front photo. A side cover (inner_left and inner_right) is hinged on the left edge, and
// opening it shows inner_left on the back of the cover and inner_right on the panel behind.
// An up cover (inner_top and inner_bottom) is hinged on the top edge and lifts to show
// inner_top on the back of the cover and inner_bottom on the panel below.
export default class extends Controller {
  static targets = [ "stage", "status", "toolbar", "spinButton", "strafeButton", "fullscreenButton", "coverButton", "coverIcon" ]
  static values = { textures: Object, detailTextures: Object, dimensions: Object, flipCover: String }

  async connect() {
    try {
      this.THREE = await import("three")
      const { OrbitControls } = await import("three/addons/controls/OrbitControls.js")
      if (!this.element.isConnected) return

      this.#buildScene(OrbitControls)
      this.toolbarTarget.hidden = false
      if (this.coverHinge && this.hasCoverIconTarget) this.coverIconTarget.hidden = false
      await this.#applyTextures(this.texturesValue)
    } catch (error) {
      console.error("Box viewer could not start", error)
      this.#teardown()
      this.#showStatus("The 3D view isn't available in this browser, so here's the front of the box.")
    }
  }

  disconnect() {
    this.#teardown()
  }

  zoomIn() {
    this.#dolly(0.8)
  }

  zoomOut() {
    this.#dolly(1.25)
  }

  reset() {
    this.#moveCamera(HOME_DIRECTION, this.homeDistance)
  }

  show({ params: { face } }) {
    this.#setSpin(false)
    this.#moveCamera(VIEW_DIRECTIONS[face], this.homeDistance)
  }

  toggleSpin() {
    this.#setSpin(!this.controls?.autoRotate)
  }

  toggleCover() {
    if (!this.coverHinge) return

    this.#setSpin(false)
    this.#setCoverOpen(!this.coverOpen)
  }

  toggleStrafe() {
    if (this.controls) this.#setStrafe(this.controls.mouseButtons.LEFT !== this.THREE.MOUSE.PAN)
  }

  toggleFullscreen() {
    if (document.fullscreenElement) {
      document.exitFullscreen()
    } else if (document.fullscreenEnabled) {
      this.element.requestFullscreen()
    } else {
      // iPhones only allow full screen for video, so fill the window instead.
      this.element.classList.toggle(EXPANDED_CLASS)
      this.fullscreenChanged()
    }
  }

  fullscreenChanged() {
    const fullscreen = document.fullscreenElement === this.element || this.#expanded
    this.fullscreenButtonTarget.textContent = fullscreen ? "Exit full screen" : "Full screen"
    this.#resize()
    if (fullscreen) this.#loadDetail()
  }

  keydown(event) {
    if (!this.controls || event.target.closest("input, textarea, select")) return

    if (STRAFE_KEYS[event.key]) {
      this.#strafe(...STRAFE_KEYS[event.key])
      event.preventDefault()
      return
    }

    if (event.key === "Escape" && this.#expanded) return this.toggleFullscreen()

    switch (event.key) {
      case "+": case "=": this.zoomIn(); break
      case "-": case "_": this.zoomOut(); break
      case "r": case "R": this.reset(); break
      case "s": case "S": this.toggleStrafe(); break
      case "o": case "O": if (!this.coverHinge) return; this.toggleCover(); break
      case "f": case "F": this.toggleFullscreen(); break
      default: return
    }
    event.preventDefault()
  }

  get #expanded() {
    return this.element.classList.contains(EXPANDED_CLASS)
  }

  // Scene

  #buildScene(OrbitControls) {
    const THREE = this.THREE
    const { width, height, depth } = this.dimensionsValue
    const scale = 2 / Math.max(width, height, depth)
    const size = new THREE.Vector3(width * scale, height * scale, depth * scale)

    this.renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true })
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2))
    this.renderer.outputColorSpace = THREE.SRGBColorSpace
    this.renderer.domElement.classList.add("box-viewer__canvas")

    this.scene = new THREE.Scene()
    this.scene.add(new THREE.AmbientLight(0xffffff, 1.8))
    const keyLight = new THREE.DirectionalLight(0xffffff, 1.4)
    keyLight.position.set(2, 3, 4)
    this.scene.add(keyLight)
    const rimLight = new THREE.DirectionalLight(RIM_LIGHT_COLOR, 1.6)
    rimLight.position.set(-3, 1.5, -4)
    this.scene.add(rimLight)

    const coverFaces = COVER_FACES[this.flipCoverValue]
    const faces = coverFaces ? [ ...FACE_ORDER, ...coverFaces ] : FACE_ORDER
    this.materials = Object.fromEntries(faces.map((face) => [ face, new THREE.MeshStandardMaterial({ color: BLANK_FACE_COLOR, roughness: 0.85 }) ]))
    this.geometry = new THREE.BoxGeometry(size.x, size.y, size.z)

    // With a flip cover, the front photo moves onto the cover and the box itself shows what's behind it.
    const boxFaces = FACE_ORDER.map((face) => face === "front" && coverFaces ? coverFaces[1] : face)
    this.box = new THREE.Mesh(this.geometry, boxFaces.map((face) => this.materials[face]))
    this.scene.add(this.box)
    if (coverFaces) this.#buildCover(size, coverFaces)

    const reach = size.clone().multiplyScalar(0.5 + STRAFE_MARGIN)
    this.boxReach = new THREE.Box3(reach.clone().negate(), reach)
    this.strafeBounds = this.boxReach.clone()
    this.size = size

    const radius = size.length() / 2
    this.homeDistance = radius * 3.2
    this.camera = new THREE.PerspectiveCamera(FIELD_OF_VIEW, 1, 0.01, 100)

    this.controls = new OrbitControls(this.camera, this.renderer.domElement)
    this.renderer.domElement.style.touchAction = "" // OrbitControls blocks page scrolling; the stylesheet decides instead.
    this.controls.enableDamping = true
    this.controls.minDistance = radius * 1.1
    this.controls.maxDistance = radius * 8
    this.controls.autoRotateSpeed = 1.5
    this.controls.addEventListener("start", () => this.#setSpin(false))
    this.controls.addEventListener("change", () => {
      if (this.camera.position.distanceTo(this.controls.target) < this.homeDistance * DETAIL_ZOOM) this.#loadDetail()
    })
    this.#placeCamera(HOME_DIRECTION, this.homeDistance)

    this.stageTarget.querySelector(".box-cover")?.setAttribute("hidden", "")
    this.stageTarget.prepend(this.renderer.domElement)

    this.resizeObserver = new ResizeObserver(() => this.#resize())
    this.resizeObserver.observe(this.stageTarget)
    this.#resize()

    this.#setSpin(!window.matchMedia("(prefers-reduced-motion: reduce)").matches)
    this.renderer.setAnimationLoop(() => this.#render())
  }

  #buildCover(size, [ innerFace ]) {
    const THREE = this.THREE
    const flipsUp = this.flipCoverValue === "up"

    this.coverEdgeMaterial = new THREE.MeshStandardMaterial({ color: COVER_EDGE_COLOR, roughness: 0.9 })
    this.coverGeometry = new THREE.BoxGeometry(size.x, size.y, COVER_THICKNESS)
    const edges = [ this.coverEdgeMaterial, this.coverEdgeMaterial, this.coverEdgeMaterial, this.coverEdgeMaterial ]
    const cover = new THREE.Mesh(this.coverGeometry, [ ...edges, this.materials.front, this.materials[innerFace] ])

    // The hinge sits on the front left edge, turning about the vertical axis, or on the front top
    // edge, turning about the horizontal one. Either way the cover swings open towards the viewer.
    this.coverHinge = new THREE.Group()
    if (flipsUp) {
      cover.position.set(0, -size.y / 2, COVER_THICKNESS / 2)
      this.coverHinge.position.set(0, size.y / 2, size.z / 2)
      this.coverAxis = "x"
      this.coverPivot = new THREE.Vector3(0, size.y / 2, size.z / 2)
      this.#turnUVsHalfway(this.coverGeometry, 5)
    } else {
      cover.position.set(size.x / 2, 0, COVER_THICKNESS / 2)
      this.coverHinge.position.set(-size.x / 2, 0, size.z / 2)
      this.coverAxis = "y"
      this.coverPivot = new THREE.Vector3(-size.x / 2, 0, size.z / 2)
    }
    this.coverHinge.add(cover)
    this.scene.add(this.coverHinge)
    this.coverOpen = false
  }

  // Swinging a cover over its top edge turns its back face upside down, so the photo on it is
  // turned round to read the right way up once the cover is lifted.
  #turnUVsHalfway(geometry, faceIndex) {
    const uv = geometry.attributes.uv
    const { start, count } = geometry.groups[faceIndex]
    const vertices = new Set(Array.from({ length: count }, (_, i) => geometry.index.getX(start + i)))
    vertices.forEach((vertex) => uv.setXY(vertex, 1 - uv.getX(vertex), 1 - uv.getY(vertex)))
    uv.needsUpdate = true
  }

  #setCoverOpen(open) {
    this.coverOpen = open
    const label = open ? "Close cover" : "Open cover"
    this.coverButtonTarget.setAttribute("aria-pressed", String(open))
    this.coverButtonTarget.textContent = label
    if (this.hasCoverIconTarget) {
      this.coverIconTarget.setAttribute("aria-pressed", String(open))
      this.coverIconTarget.setAttribute("aria-label", label)
      this.coverIconTarget.title = `${label} (O)`
    }

    const to = open ? -COVER_OPEN_ANGLE : 0
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.coverAnimation = null
      this.#turnCover(to)
    } else {
      this.coverAnimation = { from: this.coverHinge.rotation[this.coverAxis], to, startedAt: performance.now(), duration: COVER_DURATION }
    }

    if (open && this.coverAxis === "x") {
      this.#moveCamera(OPEN_UP_COVER_DIRECTION, this.#distanceToFit(this.size.x, this.size.y * 2) * OPEN_UP_COVER_MARGIN, this.coverPivot)
    } else if (open) {
      this.#moveCamera(OPEN_COVER_DIRECTION, this.homeDistance * OPEN_COVER_DISTANCE, this.coverPivot)
    } else {
      this.reset()
    }
  }

  #stepCover() {
    const { from, to, startedAt, duration } = this.coverAnimation
    const progress = Math.min((performance.now() - startedAt) / duration, 1)
    const eased = progress < 0.5 ? 4 * progress ** 3 : 1 - Math.pow(-2 * progress + 2, 3) / 2

    this.#turnCover(from + (to - from) * eased)
    if (progress === 1) this.coverAnimation = null
  }

  // Turns the cover and lets the view strafe out over it while it's open.
  #turnCover(angle) {
    this.coverHinge.rotation[this.coverAxis] = angle
    this.coverHinge.updateMatrixWorld(true)
    const coverReach = new this.THREE.Box3().setFromObject(this.coverHinge).expandByScalar(Math.max(...this.size.toArray()) * STRAFE_MARGIN)
    this.strafeBounds = this.boxReach.clone().union(coverReach)
  }

  #loadDetail() {
    if (this.detailRequested || !this.renderer) return
    this.detailRequested = true

    // GPUs that can't hold a 4096px texture would only shrink the download again.
    if (this.renderer.capabilities.maxTextureSize < 4096) return
    this.#applyTextures(this.detailTexturesValue)
  }

  async #applyTextures(urls) {
    const THREE = this.THREE
    const loader = new THREE.TextureLoader()
    const anisotropy = this.renderer.capabilities.getMaxAnisotropy()

    await Promise.all(Object.keys(this.materials).map(async (face) => {
      const url = urls[face]
      if (!url) return

      try {
        const texture = await loader.loadAsync(url)
        const material = this.materials?.[face]
        if (!material) return texture.dispose()

        texture.colorSpace = THREE.SRGBColorSpace
        texture.anisotropy = anisotropy
        material.map?.dispose()
        material.map = texture
        material.color.set(0xffffff)
        material.needsUpdate = true
      } catch (error) {
        console.warn(`Box viewer could not load the ${face} photo`, error)
      }
    }))
  }

  #render() {
    if (this.animation) this.#stepAnimation()
    if (this.coverAnimation) this.#stepCover()
    this.controls.update()
    this.#keepInBounds()
    this.renderer.render(this.scene, this.camera)
  }

  #resize() {
    if (!this.renderer) return

    const { clientWidth: width, clientHeight: height } = this.stageTarget
    if (!width || !height) return

    this.renderer.setSize(width, height, false)
    this.camera.aspect = width / height
    this.camera.fov = this.#fieldOfView(this.camera.aspect)
    this.camera.updateProjectionMatrix()
  }

  // Camera

  // The camera's angle is measured top to bottom, so on a screen taller than it is wide (a phone
  // in full screen) it opens up until the box fits across as well.
  #fieldOfView(aspect) {
    if (aspect >= 1) return FIELD_OF_VIEW

    const { degToRad, radToDeg } = this.THREE.MathUtils
    return radToDeg(2 * Math.atan(Math.tan(degToRad(FIELD_OF_VIEW / 2)) / aspect))
  }

  // How far back the camera has to sit for a width by height area to fill the view.
  #distanceToFit(width, height) {
    const halfFov = this.THREE.MathUtils.degToRad(this.camera.fov / 2)
    return Math.max(height, width / this.camera.aspect) / (2 * Math.tan(halfFov))
  }

  #placeCamera(direction, distance) {
    const position = new this.THREE.Vector3(...direction).normalize().multiplyScalar(distance)
    this.camera.position.copy(position)
    this.controls.target.set(0, 0, 0)
    this.controls.update()
  }

  #moveCamera(direction, distance, target = new this.THREE.Vector3()) {
    if (!this.camera) return

    const offset = new this.THREE.Vector3(...direction).normalize().multiplyScalar(distance)
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.camera.position.copy(target).add(offset)
      this.controls.target.copy(target)
      return
    }

    this.animation = {
      fromOffset: this.camera.position.clone().sub(this.controls.target),
      toOffset: offset,
      fromTarget: this.controls.target.clone(),
      toTarget: target,
      startedAt: performance.now(),
      duration: 450
    }
  }

  #stepAnimation() {
    const { fromOffset, toOffset, fromTarget, toTarget, startedAt, duration } = this.animation
    const progress = Math.min((performance.now() - startedAt) / duration, 1)
    const eased = 1 - Math.pow(1 - progress, 3)

    // Swing around the box rather than through it.
    const length = fromOffset.length() + (toOffset.length() - fromOffset.length()) * eased
    this.controls.target.copy(fromTarget).lerp(toTarget, eased)
    this.camera.position.copy(fromOffset).lerp(toOffset, eased).setLength(length).add(this.controls.target)

    if (progress === 1) this.animation = null
  }

  #dolly(factor) {
    if (!this.camera) return

    const offset = this.camera.position.clone().sub(this.controls.target)
    const distance = Math.min(Math.max(offset.length() * factor, this.controls.minDistance), this.controls.maxDistance)
    this.camera.position.copy(this.controls.target).add(offset.setLength(distance))
  }

  #strafe(right, up) {
    if (!this.camera) return

    this.animation = null
    const step = this.camera.position.distanceTo(this.controls.target) * STRAFE_STEP
    const offset = new this.THREE.Vector3()
      .addScaledVector(new this.THREE.Vector3().setFromMatrixColumn(this.camera.matrix, 0), right * step)
      .addScaledVector(new this.THREE.Vector3().setFromMatrixColumn(this.camera.matrix, 1), up * step)

    this.camera.position.add(offset)
    this.controls.target.add(offset)
  }

  // Slides the camera and its target back together, so hitting the edge never turns the view.
  #keepInBounds() {
    const target = this.controls.target
    const correction = this.strafeBounds.clampPoint(target, new this.THREE.Vector3()).sub(target)
    if (correction.lengthSq() === 0) return

    this.camera.position.add(correction)
    target.add(correction)
  }

  #setStrafe(strafing) {
    if (!this.controls) return

    const { MOUSE, TOUCH } = this.THREE
    this.controls.mouseButtons.LEFT = strafing ? MOUSE.PAN : MOUSE.ROTATE
    this.controls.mouseButtons.RIGHT = strafing ? MOUSE.ROTATE : MOUSE.PAN
    this.controls.touches.ONE = strafing ? TOUCH.PAN : TOUCH.ROTATE
    this.strafeButtonTarget.setAttribute("aria-pressed", String(strafing))
    this.stageTarget.classList.toggle("box-viewer__stage--strafing", strafing)
  }

  #setSpin(spinning) {
    if (!this.controls) return

    this.controls.autoRotate = spinning
    this.spinButtonTarget.setAttribute("aria-pressed", String(spinning))
  }

  // Lifecycle

  #showStatus(message) {
    this.statusTarget.textContent = message
    this.statusTarget.hidden = false
  }

  #teardown() {
    this.element.classList.remove(EXPANDED_CLASS)
    this.resizeObserver?.disconnect()
    this.renderer?.setAnimationLoop(null)
    this.controls?.dispose()
    Object.values(this.materials ?? {}).forEach((material) => { material.map?.dispose(); material.dispose() })
    this.geometry?.dispose()
    this.coverGeometry?.dispose()
    this.coverEdgeMaterial?.dispose()
    this.renderer?.domElement.remove()
    this.renderer?.dispose()

    this.stageTarget.querySelector(".box-cover")?.removeAttribute("hidden")
    if (this.hasToolbarTarget) this.toolbarTarget.hidden = true
    if (this.hasCoverButtonTarget) {
      this.coverButtonTarget.setAttribute("aria-pressed", "false")
      this.coverButtonTarget.textContent = "Open cover"
    }
    if (this.hasCoverIconTarget) {
      this.coverIconTarget.hidden = true
      this.coverIconTarget.setAttribute("aria-pressed", "false")
      this.coverIconTarget.setAttribute("aria-label", "Open cover")
      this.coverIconTarget.title = "Open cover (O)"
    }
    this.renderer = this.controls = this.materials = this.geometry = this.camera = this.scene = null
    this.coverHinge = this.coverGeometry = this.coverEdgeMaterial = this.coverAnimation = this.animation = null
    this.coverAxis = this.coverPivot = null
    this.coverOpen = false
    this.detailRequested = false
  }
}
