"use client"

import { useEffect, useRef } from "react"

import type { AgentView } from "@/scene/types"
import { useFittedShelf } from "@/components/use-fitted-shelf"

const AGENTS: AgentView[] = [
  {
    id: "corner-tidepool",
    provider: "codex",
    project: "tidepool",
    path: "~/code/tidepool",
    phase: "working",
    kind: "typing",
    activity: "editing tide.rs",
    activityPlain: "editing a file",
    phaseSince: 0,
    workingSince: 0,
    tasksDone: 3,
    hat: 1,
  },
  {
    id: "corner-notes",
    provider: "copilot",
    project: "field-notes",
    path: "~/code/field-notes",
    phase: "idle",
    phaseSince: 0,
    tasksDone: 6,
    hat: 2,
  },
]

/** The menu-bar glyph from mac/Sources/Deskmates/Icons.swift, path for path. */
function MenuBarRobot() {
  return (
    <svg viewBox="0 0 18 18" width="18" height="18" aria-hidden="true">
      <path d="M4.6 5.2C4.6.6 13.4.6 13.4 5.2Z" fill="currentColor" />
      <rect x="2.2" y="4.4" width="13.6" height="1.9" rx=".95" fill="currentColor" />
      <rect
        x="3.75"
        y="6.75"
        width="10.5"
        height="9"
        rx="2.6"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.5"
      />
      <circle cx="7.05" cy="10.55" r=".95" fill="currentColor" />
      <circle cx="10.95" cy="10.55" r=".95" fill="currentColor" />
    </svg>
  )
}

/**
 * A corner of a Mac desktop drawn in the page's own world: wallpaper, the menu
 * bar with the deskmates robot, a window, and the real shelf scene sitting on
 * the desktop under it. Illustration only, so it's one image to assistive tech.
 */
export function DesktopCorner() {
  const figureRef = useRef<HTMLDivElement>(null)
  const { frameRef, boxRef, mountRef, shelf } = useFittedShelf({
    label: "Shelf on a desktop",
    min: 0.3,
    max: 1.2,
  })

  useEffect(() => {
    const now = Date.now()
    shelf.setAgents(
      AGENTS.map((a) => ({
        ...a,
        phaseSince: now,
        workingSince: a.workingSince === undefined ? undefined : now,
      }))
    )
    const io = new IntersectionObserver(([entry]) =>
      shelf.setOptions({ paused: !entry.isIntersecting })
    )
    if (figureRef.current) io.observe(figureRef.current)
    return () => io.disconnect()
  }, [shelf])

  return (
    <div
      ref={figureRef}
      className="desk-corner"
      role="img"
      aria-label="A corner of a Mac desktop: the deskmates robot in the menu bar, a window, and the shelf on the desktop beneath it with two robots, one typing and one resting."
    >
      <div className="desk-corner-bar" aria-hidden="true">
        <MenuBarRobot />
      </div>
      <div ref={frameRef} className="desk-corner-shelf" aria-hidden="true" inert>
        <div ref={boxRef} className="relative">
          <div ref={mountRef} className="absolute top-0 left-0 origin-top-left" />
        </div>
      </div>
      <div className="desk-corner-window" aria-hidden="true">
        <div className="desk-corner-dots">
          <span />
          <span />
          <span />
        </div>
        <i />
        <i />
        <i />
      </div>
    </div>
  )
}
