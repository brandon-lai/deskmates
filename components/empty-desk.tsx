"use client"

import { useEffect } from "react"

import { useFittedShelf } from "@/components/use-fitted-shelf"

/** The scene's own empty cubby, for pages where nobody is working. */
export function EmptyDesk({ caption }: { caption: string }) {
  const { frameRef, boxRef, mountRef, shelf } = useFittedShelf({
    label: "An empty desk",
    min: 1,
    max: 1.8,
  })

  useEffect(() => {
    shelf.setOptions({ emptyCaption: caption })
    shelf.setAgents([])
  }, [shelf, caption])

  return (
    <div ref={frameRef} className="w-full lg:w-[18rem]" aria-hidden="true">
      <div ref={boxRef} className="relative h-[337px]">
        <div ref={mountRef} className="absolute top-0 left-0 origin-top-left" />
      </div>
    </div>
  )
}
