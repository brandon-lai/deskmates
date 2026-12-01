"use client"

import { useCallback, useEffect, useRef, useState } from "react"
import { Dialog as DialogPrimitive } from "@base-ui/react/dialog"

import { createCard, type Card } from "@/scene/note"
import type { AgentDetail, AgentView, Theme } from "@/scene/types"
import { DialogOverlay, DialogPortal } from "@/components/ui/dialog"

export interface OpenCard {
  agent: AgentView
  detail: AgentDetail | null
  hat: number
}

/**
 * A robot's card on the site: the same card the Mac app shows in its panel,
 * in a dialog. Focus goes to the card and comes back to the robot's cubby.
 */
export function AgentCardDialog({
  card,
  theme,
  returnFocus,
  onClose,
  onHide,
}: {
  card: OpenCard | null
  theme: Theme
  /** The cubby button that opened the card. */
  returnFocus: () => HTMLElement | null
  onClose: () => void
  onHide: (id: string) => void
}) {
  const cardRef = useRef<Card | null>(null)
  const [instance, setInstance] = useState<Card | null>(null)
  const open = card !== null
  // Keep the last card's content on screen while the dialog fades out.
  const [shown, setShown] = useState<OpenCard | null>(card)
  if (card && card !== shown) setShown(card)

  const handlers = useRef({ onClose, onHide })
  useEffect(() => {
    handlers.current = { onClose, onHide }
  })

  // Made as the popup mounts, before the dialog moves focus into it.
  const mountRef = useCallback((node: HTMLDivElement | null) => {
    if (!node) return
    const made = createCard({
      host: "web",
      onClose: () => handlers.current.onClose(),
      onAction: (a) => {
        if (a.type === "hide") handlers.current.onHide(a.id)
      },
    })
    node.append(made.element)
    cardRef.current = made
    setInstance(made)
    return () => {
      made.destroy()
      cardRef.current = null
      setInstance(null)
    }
  }, [])

  useEffect(() => {
    if (!instance || !shown) return
    instance.set(shown.agent, shown.detail, shown.hat, {
      theme,
      showFileNames: true,
    })
  }, [instance, shown, theme])

  return (
    <DialogPrimitive.Root
      open={open}
      onOpenChange={(next) => {
        if (!next) onClose()
      }}
    >
      <DialogPortal>
        <DialogOverlay className="bg-(--scrim) supports-backdrop-filter:backdrop-blur-none" />
        <DialogPrimitive.Viewport className="fixed inset-0 z-50 grid place-items-center p-3">
          <DialogPrimitive.Popup
            aria-labelledby={instance?.titleId}
            initialFocus={() => cardRef.current?.element ?? true}
            finalFocus={() => returnFocus() ?? true}
            className="agent-card w-full max-w-[25rem] outline-none"
          >
            <div ref={mountRef} className="agent-card-mount" />
          </DialogPrimitive.Popup>
        </DialogPrimitive.Viewport>
      </DialogPortal>
    </DialogPrimitive.Root>
  )
}
