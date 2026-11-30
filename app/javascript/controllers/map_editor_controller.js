import { Controller } from "@hotwired/stimulus"

// Keeper's map editor: draw rooms, doors, paths, and labels on a 1200 x 800 SVG canvas,
// then save it as the scene map. The drawing is also saved as JSON so it can be edited again.
//
// Shapes:
//   { type: "rect",    x, y, w, h,          stroke, width, dash, fill }
//   { type: "ellipse", cx, cy, rx, ry,      stroke, width, dash, fill }
//   { type: "line",    x1, y1, x2, y2,      stroke, width, dash }
//   { type: "path",    points: [[x, y]...], stroke, width, dash }
//   { type: "text",    x, y, text, size,    stroke }
const NS = "http://www.w3.org/2000/svg"
const WIDTH = 1200
const HEIGHT = 800

export default class extends Controller {
  static targets = [
    "svg", "shapes", "overlay", "gridRect", "gridPattern", "gridPath", "backgroundRect",
    "tool", "stroke", "width", "widthLabel", "dash", "fill", "noFill", "fontSize",
    "showGrid", "gridSize", "snap", "background", "status", "saveButton",
  ]
  static values = { drawing: Object, pins: Array, saveUrl: String }

  connect() {
    const drawing = this.drawingValue || {}
    this.shapes = Array.isArray(drawing.shapes) ? drawing.shapes : []
    this.settings = Object.assign({ background: "#1f1a15", grid: true, gridSize: 40 }, drawing.settings || {})
    this.undoStack = []
    this.redoStack = []
    this.selected = null
    this.tool = "rect"
    this.dirty = false

    this.backgroundTarget.value = this.settings.background
    this.showGridTarget.checked = this.settings.grid
    this.gridSizeTarget.value = String(this.settings.gridSize)

    this.svgTarget.addEventListener("pointerdown", this.down)
    this.keydown = this.keydown.bind(this)
    document.addEventListener("keydown", this.keydown)
    this.beforeUnload = (event) => { if (this.dirty) { event.preventDefault(); event.returnValue = "" } }
    window.addEventListener("beforeunload", this.beforeUnload)

    this.highlightTool()
    this.applySettings()
    this.render()
  }

  disconnect() {
    document.removeEventListener("keydown", this.keydown)
    window.removeEventListener("beforeunload", this.beforeUnload)
  }

  // ---------------------------------------------------------------- toolbar

  pickTool(event) {
    this.tool = event.currentTarget.dataset.tool
    if (this.tool !== "select") this.selected = null
    this.highlightTool()
    this.render()
  }

  highlightTool() {
    this.toolTargets.forEach((button) => button.classList.toggle("active", button.dataset.tool === this.tool))
    this.svgTarget.dataset.tool = this.tool
  }

  currentStyle() {
    return {
      stroke: this.strokeTarget.value,
      width: Number(this.widthTarget.value),
      dash: this.dashTarget.value,
      fill: this.noFillTarget.checked ? "none" : this.fillTarget.value,
      size: Number(this.fontSizeTarget.value),
    }
  }

  // Style controls also restyle the selected shape
  styleChanged() {
    this.widthLabelTarget.textContent = this.widthTarget.value
    if (this.selected === null) return

    this.remember()
    const shape = this.shapes[this.selected]
    const style = this.currentStyle()
    shape.stroke = style.stroke
    if (shape.type === "text") {
      shape.size = style.size
    } else {
      shape.width = style.width
      shape.dash = style.dash
      if (shape.type === "rect" || shape.type === "ellipse") shape.fill = style.fill
    }
    this.render()
  }

  settingsChanged() {
    this.settings.background = this.backgroundTarget.value
    this.settings.grid = this.showGridTarget.checked
    this.settings.gridSize = Number(this.gridSizeTarget.value)
    this.dirty = true
    this.applySettings()
  }

  applySettings() {
    const size = this.settings.gridSize
    this.backgroundRectTarget.setAttribute("fill", this.settings.background)
    this.gridPatternTarget.setAttribute("width", size)
    this.gridPatternTarget.setAttribute("height", size)
    this.gridPathTarget.setAttribute("d", `M ${size} 0 L 0 0 0 ${size}`)
    this.gridRectTarget.style.display = this.settings.grid ? "" : "none"
  }

  // ---------------------------------------------------------------- history

  remember() {
    this.undoStack.push(JSON.stringify(this.shapes))
    if (this.undoStack.length > 100) this.undoStack.shift()
    this.redoStack = []
    this.dirty = true
  }

  undo() {
    if (!this.undoStack.length) return
    this.redoStack.push(JSON.stringify(this.shapes))
    this.shapes = JSON.parse(this.undoStack.pop())
    this.selected = null
    this.render()
  }

  redo() {
    if (!this.redoStack.length) return
    this.undoStack.push(JSON.stringify(this.shapes))
    this.shapes = JSON.parse(this.redoStack.pop())
    this.selected = null
    this.render()
  }

  deleteSelected() {
    if (this.selected === null) return
    this.remember()
    this.shapes.splice(this.selected, 1)
    this.selected = null
    this.render()
  }

  clearAll() {
    if (!this.shapes.length || !window.confirm("Remove everything from this map?")) return
    this.remember()
    this.shapes = []
    this.selected = null
    this.render()
  }

  keydown(event) {
    if (["INPUT", "TEXTAREA", "SELECT"].includes(document.activeElement?.tagName)) return
    const mod = event.metaKey || event.ctrlKey

    if (mod && event.key.toLowerCase() === "z") {
      event.preventDefault()
      event.shiftKey ? this.redo() : this.undo()
    } else if (event.key === "Delete" || event.key === "Backspace") {
      if (this.selected !== null) { event.preventDefault(); this.deleteSelected() }
    } else if (!mod) {
      const tool = { v: "select", r: "rect", o: "ellipse", l: "line", p: "pen", t: "text" }[event.key.toLowerCase()]
      if (tool) {
        this.tool = tool
        if (tool !== "select") this.selected = null
        this.highlightTool()
        this.render()
      }
    }
  }

  // ---------------------------------------------------------------- pointer

  point(event, snap = true) {
    const matrix = this.svgTarget.getScreenCTM().inverse()
    const p = new DOMPoint(event.clientX, event.clientY).matrixTransform(matrix)
    let x = Math.min(WIDTH, Math.max(0, p.x))
    let y = Math.min(HEIGHT, Math.max(0, p.y))
    if (snap && this.snapTarget.checked) {
      const step = this.settings.gridSize / 2
      x = Math.round(x / step) * step
      y = Math.round(y / step) * step
    }
    return [Math.round(x * 10) / 10, Math.round(y * 10) / 10]
  }

  down = (event) => {
    if (event.button !== 0) return
    event.preventDefault()
    try { this.svgTarget.setPointerCapture(event.pointerId) } catch (_) {}

    if (this.tool === "select") return this.startMove(event)
    if (this.tool === "text") return this.addText(event)

    const style = this.currentStyle()
    const [x, y] = this.point(event, this.tool !== "pen")
    const base = { stroke: style.stroke, width: style.width, dash: style.dash }

    if (this.tool === "rect") this.draft = { type: "rect", x, y, w: 0, h: 0, fill: style.fill, ...base, _x: x, _y: y }
    if (this.tool === "ellipse") this.draft = { type: "ellipse", cx: x, cy: y, rx: 0, ry: 0, fill: style.fill, ...base, _x: x, _y: y }
    if (this.tool === "line") this.draft = { type: "line", x1: x, y1: y, x2: x, y2: y, ...base }
    if (this.tool === "pen") this.draft = { type: "path", points: [[x, y]], ...base }

    this.track((e) => this.growDraft(e), () => this.finishDraft())
  }

  track(onMove, onUp) {
    const move = (e) => onMove(e)
    const up = (e) => {
      this.svgTarget.removeEventListener("pointermove", move)
      this.svgTarget.removeEventListener("pointerup", up)
      this.svgTarget.removeEventListener("pointercancel", up)
      onUp(e)
    }
    this.svgTarget.addEventListener("pointermove", move)
    this.svgTarget.addEventListener("pointerup", up)
    this.svgTarget.addEventListener("pointercancel", up)
  }

  growDraft(event) {
    const d = this.draft
    if (!d) return

    if (d.type === "path") {
      const [x, y] = this.point(event, false)
      const [lx, ly] = d.points[d.points.length - 1]
      if (Math.hypot(x - lx, y - ly) >= 4) d.points.push([x, y])
    } else {
      const [x, y] = this.point(event)
      if (d.type === "rect") {
        d.x = Math.min(d._x, x); d.y = Math.min(d._y, y); d.w = Math.abs(x - d._x); d.h = Math.abs(y - d._y)
      } else if (d.type === "ellipse") {
        d.rx = Math.abs(x - d._x); d.ry = Math.abs(y - d._y)
        if (event.shiftKey) d.rx = d.ry = Math.max(d.rx, d.ry)
      } else if (d.type === "line") {
        d.x2 = x; d.y2 = y
      }
    }
    this.renderOverlay()
  }

  finishDraft() {
    const d = this.draft
    this.draft = null
    if (!d) return

    const big = {
      rect: () => d.w >= 4 && d.h >= 4,
      ellipse: () => d.rx >= 3 && d.ry >= 3,
      line: () => Math.hypot(d.x2 - d.x1, d.y2 - d.y1) >= 4,
      path: () => d.points.length >= 2,
    }[d.type]()

    if (big) {
      delete d._x
      delete d._y
      this.remember()
      this.shapes.push(d)
    }
    this.render()
  }

  addText(event) {
    const label = window.prompt("Label text")
    if (!label || !label.trim()) return
    const [x, y] = this.point(event)
    const style = this.currentStyle()
    this.remember()
    this.shapes.push({ type: "text", x, y, text: label.trim().slice(0, 80), size: style.size, stroke: style.stroke })
    this.render()
  }

  startMove(event) {
    const hit = event.target.closest("[data-index]")
    if (!hit) {
      this.selected = null
      this.render()
      return
    }

    this.selected = Number(hit.dataset.index)
    this.loadStyleFrom(this.shapes[this.selected])
    const start = this.point(event)
    const original = JSON.stringify(this.shapes[this.selected])
    let moved = false

    this.render()
    this.track((e) => {
      const [x, y] = this.point(e)
      const dx = x - start[0]
      const dy = y - start[1]
      if (!moved && (dx || dy)) { this.undoStack.push(JSON.stringify(this.shapes)); this.redoStack = []; moved = true }
      this.shapes[this.selected] = this.translate(JSON.parse(original), dx, dy)
      this.render()
    }, () => { if (moved) this.dirty = true })
  }

  translate(shape, dx, dy) {
    if (shape.type === "rect" || shape.type === "text") { shape.x += dx; shape.y += dy }
    if (shape.type === "ellipse") { shape.cx += dx; shape.cy += dy }
    if (shape.type === "line") { shape.x1 += dx; shape.y1 += dy; shape.x2 += dx; shape.y2 += dy }
    if (shape.type === "path") shape.points = shape.points.map(([x, y]) => [x + dx, y + dy])
    return shape
  }

  // Show the selected shape's style in the toolbar so edits start from it
  loadStyleFrom(shape) {
    this.strokeTarget.value = shape.stroke
    if (shape.type === "text") {
      this.fontSizeTarget.value = shape.size
      return
    }
    this.widthTarget.value = shape.width
    this.widthLabelTarget.textContent = shape.width
    this.dashTarget.value = shape.dash
    if (shape.fill !== undefined) {
      this.noFillTarget.checked = shape.fill === "none"
      if (shape.fill !== "none") this.fillTarget.value = shape.fill
    }
  }

  // ---------------------------------------------------------------- drawing

  render() {
    this.shapesTarget.replaceChildren(...this.shapes.map((shape, index) => this.element_for(shape, index)))
    this.renderOverlay()
  }

  renderOverlay() {
    const parts = []

    // Clue pins, for reference only
    this.pinsValue.forEach(([px, py], i) => {
      const g = this.node("g", { opacity: 0.55, "pointer-events": "none" })
      g.append(this.node("circle", { cx: px * 12, cy: py * 8, r: 13, fill: "#d6a548", stroke: "#1a1207", "stroke-width": 2 }))
      const label = this.node("text", { x: px * 12, y: py * 8 + 5, "text-anchor": "middle", "font-size": 14, "font-weight": 700, fill: "#1a1207", "font-family": "sans-serif" })
      label.textContent = i + 1
      g.append(label)
      parts.push(g)
    })

    if (this.draft) {
      const preview = this.element_for(this.draft, null)
      preview.setAttribute("opacity", "0.8")
      preview.setAttribute("pointer-events", "none")
      parts.push(preview)
    }

    this.overlayTarget.replaceChildren(...parts)

    if (this.selected !== null) {
      const el = this.shapesTarget.querySelector(`[data-index="${this.selected}"]`)
      if (el) {
        const box = el.getBBox()
        this.overlayTarget.append(this.node("rect", {
          x: box.x - 6, y: box.y - 6, width: box.width + 12, height: box.height + 12,
          fill: "none", stroke: "#7fa7c9", "stroke-width": 2, "stroke-dasharray": "6 4", "pointer-events": "none",
        }))
      }
    }
  }

  element_for(shape, index) {
    const g = this.node("g", index === null ? {} : { "data-index": index })
    const dash = this.dashArray(shape)
    const stroke = { stroke: shape.stroke, "stroke-width": shape.width, "stroke-linecap": "round", "stroke-linejoin": "round", ...(dash ? { "stroke-dasharray": dash } : {}) }
    let el

    if (shape.type === "rect") el = this.node("rect", { x: shape.x, y: shape.y, width: shape.w, height: shape.h, rx: 3, fill: shape.fill, ...stroke })
    if (shape.type === "ellipse") el = this.node("ellipse", { cx: shape.cx, cy: shape.cy, rx: shape.rx, ry: shape.ry, fill: shape.fill, ...stroke })
    if (shape.type === "line") el = this.node("line", { x1: shape.x1, y1: shape.y1, x2: shape.x2, y2: shape.y2, ...stroke })
    if (shape.type === "path") el = this.node("path", { d: this.smoothPath(shape.points), fill: "none", ...stroke })
    if (shape.type === "text") {
      el = this.node("text", { x: shape.x, y: shape.y, fill: shape.stroke, "font-size": shape.size, "font-family": "Georgia, 'Times New Roman', serif", "text-anchor": "middle", "dominant-baseline": "middle" })
      el.textContent = shape.text
    }

    g.append(el)

    // A wide invisible copy makes thin lines easy to click
    if (index !== null && shape.type !== "text") {
      const hit = el.cloneNode()
      hit.setAttribute("stroke", "transparent")
      hit.setAttribute("stroke-width", Math.max(shape.width, 16))
      hit.removeAttribute("stroke-dasharray")
      if (shape.type === "rect" || shape.type === "ellipse") hit.setAttribute("fill", "transparent")
      hit.dataset.editorOnly = "true"
      g.append(hit)
    }

    return g
  }

  dashArray(shape) {
    const w = shape.width || 1
    if (shape.dash === "dashed") return `${w * 3} ${w * 2}`
    if (shape.dash === "dotted") return `0.1 ${w * 2.2}`
    return null
  }

  // Smooth a freehand stroke with quadratic curves through midpoints
  smoothPath(points) {
    if (points.length < 3) return `M ${points.map((p) => p.join(" ")).join(" L ")}`
    let d = `M ${points[0][0]} ${points[0][1]}`
    for (let i = 1; i < points.length - 1; i++) {
      const [x, y] = points[i]
      const [nx, ny] = points[i + 1]
      d += ` Q ${x} ${y} ${(x + nx) / 2} ${(y + ny) / 2}`
    }
    const last = points[points.length - 1]
    return d + ` L ${last[0]} ${last[1]}`
  }

  node(tag, attributes) {
    const el = document.createElementNS(NS, tag)
    Object.entries(attributes).forEach(([key, value]) => el.setAttribute(key, value))
    return el
  }

  // ---------------------------------------------------------------- save

  async save() {
    this.selected = null
    this.render()
    this.saveButtonTarget.disabled = true
    this.say("Saving…")

    try {
      const png = await this.toPng()
      const body = new FormData()
      body.append("drawing_json", JSON.stringify({ version: 1, settings: this.settings, shapes: this.shapes }))
      body.append("map_png", png, "map.png")

      const response = await fetch(this.saveUrlValue, { method: "POST", body, headers: { Accept: "application/json" }, credentials: "same-origin" })
      const result = await response.json().catch(() => ({}))

      if (response.ok && result.ok) {
        this.dirty = false
        window.location.assign(result.redirect_to)
        return
      }
      this.say(result.error || `Saving failed (HTTP ${response.status}).`, true)
    } catch (error) {
      this.say("Saving failed. Check your connection and try again.", true)
    }
    this.saveButtonTarget.disabled = false
  }

  // Draw the SVG (without editor-only overlays) onto a canvas and export a PNG
  toPng() {
    const copy = this.svgTarget.cloneNode(true)
    copy.querySelectorAll("[data-editor-only]").forEach((el) => el.remove())
    copy.setAttribute("width", WIDTH)
    copy.setAttribute("height", HEIGHT)
    const markup = new XMLSerializer().serializeToString(copy)
    const url = URL.createObjectURL(new Blob([markup], { type: "image/svg+xml" }))

    return new Promise((resolve, reject) => {
      const image = new Image()
      image.onload = () => {
        const canvas = document.createElement("canvas")
        canvas.width = WIDTH
        canvas.height = HEIGHT
        canvas.getContext("2d").drawImage(image, 0, 0, WIDTH, HEIGHT)
        URL.revokeObjectURL(url)
        canvas.toBlob((blob) => (blob ? resolve(blob) : reject(new Error("no image"))), "image/png")
      }
      image.onerror = () => { URL.revokeObjectURL(url); reject(new Error("render failed")) }
      image.src = url
    })
  }

  say(text, isError) {
    this.statusTarget.hidden = false
    this.statusTarget.textContent = text
    this.statusTarget.style.color = isError ? "var(--danger)" : "var(--muted)"
  }
}
