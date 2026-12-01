"use client"

import { useEffectEvent, useLayoutEffect, useRef, useState } from "react"

import { createShelf, type Shelf } from "@/scene/shelf"
import type { AgentView, ShelfOptions } from "@/scene/types"

// Natural shelf geometry from scene.css, measured in Chrome: an 8px frame plus
// 144px per cubby (136 wide, 8 gap). The "+N" tile adds 46px.
const FRAME = 8
const CUBBY = 144
const MORE = 46

function naturalWidth(cubbies: number, more: boolean) {
  return FRAME + CUBBY * Math.max(1, cubbies) + (more ? MORE : 0)
}

/**
 * Keeps a scene shelf scaled to the width it's given. The shelf is drawn at its
 * natural size and scaled as a whole, so the robots keep their proportions.
 * Below `min` it shows fewer cubbies and a "+N" tile rather than shrinking the
 * captions past legibility.
 */
class FittedShelf {
  private shelf?: Shelf
  private frame?: HTMLElement
  private box?: HTMLElement
  private mount?: HTMLElement
  private agents: AgentView[] = []
  private options: Partial<ShelfOptions> = {}

  constructor(
    private readonly min: number,
    private readonly max: number
  ) {}

  attach(
    shelf: Shelf,
    frame: HTMLElement,
    box: HTMLElement,
    mount: HTMLElement
  ) {
    Object.assign(this, { shelf, frame, box, mount })
    shelf.setOptions(this.options)
    shelf.setAgents(this.agents)
    this.layout()
  }

  detach() {
    this.shelf = this.frame = this.box = this.mount = undefined
  }

  setAgents(agents: AgentView[]) {
    this.agents = agents
    this.shelf?.setAgents(agents)
    this.layout()
  }

  setOptions(options: Partial<ShelfOptions>) {
    this.options = { ...this.options, ...options }
    this.shelf?.setOptions(options)
  }

  setSelected(id: string | null) {
    this.shelf?.setSelected(id)
  }

  buttonFor(id: string) {
    return this.shelf?.buttonFor(id) ?? null
  }

  hatOf(id: string) {
    return this.shelf?.hatOf(id) ?? 0
  }

  layout() {
    const { shelf, frame, box, mount } = this
    if (!shelf || !frame || !box || !mount) return
    const avail = frame.clientWidth
    if (!avail) return
    const count = this.agents.length
    let visible = Math.max(1, count)
    while (
      visible > 1 &&
      avail / naturalWidth(visible, visible < count) < this.min
    )
      visible--
    if (this.options.maxCubbies !== visible)
      this.setOptions({ maxCubbies: visible })
    const w = shelf.element.offsetWidth
    const h = shelf.element.offsetHeight
    const scale = Math.min(this.max, avail / w)
    mount.style.transform = `scale(${scale})`
    box.style.width = `${w * scale}px`
    box.style.height = `${h * scale}px`
  }
}

export function useFittedShelf({
  label,
  min,
  max,
  onSelect,
}: {
  label: string
  min: number
  max: number
  /** A robot was clicked. */
  onSelect?: (id: string) => void
}) {
  const frameRef = useRef<HTMLDivElement>(null)
  const boxRef = useRef<HTMLDivElement>(null)
  const mountRef = useRef<HTMLDivElement>(null)
  const [fitted] = useState(() => new FittedShelf(min, max))
  const handleSelect = useEffectEvent((id: string) => onSelect?.(id))

  // Measured before paint so the reserved box never shows at the wrong size.
  useLayoutEffect(() => {
    const frame = frameRef.current
    const box = boxRef.current
    const mount = mountRef.current
    if (!frame || !box || !mount) return
    const shelf = createShelf(mount, {
      host: "web",
      label,
      onSelect: (id) => handleSelect(id),
    })
    fitted.attach(shelf, frame, box, mount)
    const ro = new ResizeObserver(() => fitted.layout())
    ro.observe(frame)
    // Web fonts change caption heights once they arrive.
    document.fonts?.ready.then(() => fitted.layout())
    return () => {
      ro.disconnect()
      fitted.detach()
      shelf.destroy()
    }
  }, [fitted, label])

  return { frameRef, boxRef, mountRef, shelf: fitted }
}
