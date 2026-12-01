"use client"

import { useEffect, useRef, useState } from "react"
import Image from "next/image"
import Link from "next/link"
import { Download, Moon, Plus, Sun } from "lucide-react"

import { createDemo, type Demo } from "@/scene/demo"
import type { AgentDetail, AgentView } from "@/scene/types"
import { AgentCardDialog } from "@/components/agent-card-dialog"
import { Button, buttonVariants } from "@/components/ui/button"
import { GitHubMark } from "@/components/github-mark"
import { cn } from "@/lib/utils"
import { Clouds, Stars } from "@/components/sky"
import { useFittedShelf } from "@/components/use-fitted-shelf"
import { DOWNLOAD_URL, REPO_URL } from "@/lib/site"

const MAX_AGENTS = 6

// The opening cast depends on how much shelf fits, so the first frame is never
// cut off. Phones get two desks, one of them waving (script 2 opens on "needs
// you"); wide screens get five, which fills the stage the way the OG card does.
function openingCast(): number | number[] {
  if (window.matchMedia("(max-width: 39.99rem)").matches) return [0, 2]
  if (window.matchMedia("(min-width: 80rem)").matches) return 5
  return 3
}

export function Hero() {
  const [night, setNight] = useState(false)
  // What the demo last showed, with each robot's card, for the open card.
  const [snap, setSnap] = useState<{
    agents: AgentView[]
    details: Map<string, AgentDetail | null>
  }>({ agents: [], details: new Map() })
  const agents = snap.agents
  const [openId, setOpenId] = useState<string | null>(null)
  const count = agents.length || 3
  const stageRef = useRef<HTMLElement>(null)
  const demoRef = useRef<Demo | null>(null)
  const { frameRef, boxRef, mountRef, shelf } = useFittedShelf({
    label: "Demo shelf",
    min: 0.8,
    max: 1.5,
    onSelect: (id) => setOpenId((current) => (current === id ? null : id)),
  })
  // Focus goes back to this robot after the dialog has closed, by which time
  // openId is already null.
  const lastOpenRef = useRef<string | null>(null)
  useEffect(() => {
    if (openId) lastOpenRef.current = openId
  }, [openId])
  const openAgent = openId ? agents.find((a) => a.id === openId) : undefined
  const card = openAgent
    ? {
        agent: openAgent,
        detail: snap.details.get(openAgent.id) ?? null,
        hat: shelf.hatOf(openAgent.id),
      }
    : null

  useEffect(() => {
    shelf.setSelected(card ? card.agent.id : null)
  }, [shelf, card?.agent.id]) // eslint-disable-line react-hooks/exhaustive-deps

  useEffect(() => {
    const demo: Demo = createDemo(
      (list) => {
        shelf.setAgents(list)
        setSnap({
          agents: list,
          details: new Map(list.map((a) => [a.id, demo.detail(a.id)])),
        })
      },
      openingCast(),
      "hero"
    )
    demoRef.current = demo
    shelf.setAgents(demo.agents())
    // The demo only plays while the hero is on screen.
    const io = new IntersectionObserver(([entry]) => {
      if (entry.isIntersecting) {
        shelf.setOptions({ paused: false })
        demo.start()
      } else {
        demo.stop()
        shelf.setOptions({ paused: true })
      }
    })
    if (stageRef.current) io.observe(stageRef.current)
    return () => {
      io.disconnect()
      demo.stop()
      demoRef.current = null
    }
  }, [shelf])

  useEffect(() => {
    shelf.setOptions({ theme: night ? "night" : "day" })
  }, [shelf, night])

  return (
    <section
      ref={stageRef}
      className="stage"
      data-night={night || undefined}
      aria-labelledby="hero-title"
    >
      <Clouds />
      <div className="stage-night" aria-hidden="true">
        <Stars />
      </div>

      <header className="flex items-center justify-between gap-4">
        <Link href="/" className="wordmark" aria-label="deskmates home">
          <Image src="/deskmates.svg" alt="" width={36} height={36} priority />
          <span>deskmates</span>
        </Link>
        <a
          href={REPO_URL}
          className={cn(
            buttonVariants({ variant: "ghost" }),
            "text-(color:--stage-ink) hover:bg-(--stage-hover-fill)"
          )}
        >
          <GitHubMark />
          GitHub
        </a>
      </header>

      <div className="mt-12 max-w-[46rem] sm:mt-16 lg:mt-12">
        <h1 id="hero-title" className="hero-title">
          Your coding agents, at their desks.
        </h1>
        <p className="hero-lede">
          Claude Code, Codex and Copilot CLI as tiny robots on your desktop.
        </p>
        <div className="mt-8 flex flex-wrap gap-3">
          <a href={DOWNLOAD_URL} className={buttonVariants({ size: "lg" })}>
            <Download aria-hidden="true" />
            Download for Mac
          </a>
          <a
            href={REPO_URL}
            className={buttonVariants({ size: "lg", variant: "secondary" })}
          >
            <GitHubMark />
            Source on GitHub
          </a>
        </div>
        <p className="hero-meta">
          Free and open source. macOS 14 or later, Apple silicon and Intel.
        </p>
      </div>

      <div className="mt-12 grid gap-4 sm:mt-14 lg:mt-10">
        <div ref={frameRef} className="w-full">
          <div ref={boxRef} className="relative h-[178px] sm:h-[280px]">
            <div
              ref={mountRef}
              className="absolute top-0 left-0 origin-top-left"
            />
            <noscript>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img
                src="/shelf-still.png"
                alt="Three robots at their desks on a birch shelf: one editing cart.tsx, one thinking, and one standing up and waving because it has a question."
                width={660}
                height={280}
                className="h-full w-auto"
              />
            </noscript>
          </div>
        </div>
        <div className="flex flex-wrap gap-2">
          <Button variant="secondary" onClick={() => setNight((n) => !n)}>
            {night ? <Sun aria-hidden="true" /> : <Moon aria-hidden="true" />}
            {night ? "Lights on" : "Lights off"}
          </Button>
          <Button
            variant="secondary"
            onClick={() => demoRef.current?.add()}
            disabled={count >= MAX_AGENTS}
            focusableWhenDisabled
          >
            <Plus aria-hidden="true" />
            {count >= MAX_AGENTS ? "The shelf is full" : "Add a deskmate"}
          </Button>
        </div>
        <p className="hero-hint">
          Click a deskmate to see what it&rsquo;s working on.
        </p>
      </div>
      <AgentCardDialog
        card={card}
        theme={night ? "night" : "day"}
        returnFocus={() =>
          lastOpenRef.current ? shelf.buttonFor(lastOpenRef.current) : null
        }
        onClose={() => setOpenId(null)}
        onHide={(id) => {
          setOpenId(null)
          demoRef.current?.remove(id)
        }}
      />
    </section>
  )
}
