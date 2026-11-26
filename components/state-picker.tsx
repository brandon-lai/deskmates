"use client"

import { useEffect, useMemo, useState, type ReactNode } from "react"

import type { AgentView, Kind, Phase } from "@/scene/types"
import { Slider, SliderLabel, SliderValue } from "@/components/ui/slider"
import { ToggleGroup, ToggleGroupItem } from "@/components/ui/toggle-group"
import { useFittedShelf } from "@/components/use-fitted-shelf"

interface State {
  id: string
  label: string
  phase: Phase
  kind?: Kind
  act?: string
  plain?: string
  reason?: "permission" | "question"
  says: string
}

const STATES: State[] = [
  {
    id: "typing",
    label: "Typing",
    phase: "working",
    kind: "typing",
    act: "editing app.tsx",
    plain: "editing a file",
    says: "Hands on the keyboard while code writes itself on the monitor.",
  },
  {
    id: "reading",
    label: "Reading",
    phase: "working",
    kind: "reading",
    act: "reading README.md",
    plain: "reading a file",
    says: "Leans in while a page scrolls past.",
  },
  {
    id: "running",
    label: "Running",
    phase: "working",
    kind: "running",
    act: "running npm test",
    plain: "running a command",
    says: "Sits back and watches a command run.",
  },
  {
    id: "thinking",
    label: "Thinking",
    phase: "working",
    kind: "thinking",
    act: "thinking",
    plain: "thinking",
    says: "Eyes up, with a thought bubble.",
  },
  {
    id: "helpers",
    label: "Helpers",
    phase: "working",
    kind: "delegating",
    act: "running 2 helpers",
    plain: "running helpers",
    says: "Sends out a helper, who hops about beside the desk.",
  },
  {
    id: "needsYou",
    label: "Needs you",
    phase: "needsYou",
    reason: "permission",
    act: "run git push",
    plain: "run a command",
    says: "Stands up, looks out of the screen and waves until you answer.",
  },
  {
    id: "done",
    label: "Done",
    phase: "done",
    says: "Arms up, two hops and a check on the monitor.",
  },
  {
    id: "idle",
    label: "Idle",
    phase: "idle",
    says: "Sits back and swings its legs while the mug steams.",
  },
  {
    id: "asleep",
    label: "Asleep",
    phase: "asleep",
    says: "After 10 minutes with nothing to do, it nods off.",
  },
]

export function StatePicker({ children }: { children?: ReactNode }) {
  const [stateId, setStateId] = useState("needsYou")
  const [tasks, setTasks] = useState(4)
  const [hidden, setHidden] = useState(false)
  // When the state last changed, so the card's "Working 12s" counts from the pick.
  const [since, setSince] = useState(() => Date.now())
  const state = STATES.find((s) => s.id === stateId) ?? STATES[5]
  const { frameRef, boxRef, mountRef, shelf } = useFittedShelf({
    label: "One deskmate",
    min: 1,
    max: 2,
    onAction: (a) => {
      if (a.type === "hide") setHidden(true)
    },
  })

  const agent = useMemo<AgentView>(
    () => ({
      id: "picker",
      provider: "claude",
      project: "storefront",
      path: "~/code/storefront",
      phase: state.phase,
      kind: state.kind,
      activity: state.act,
      activityPlain: state.plain,
      reason: state.reason,
      phaseSince: since,
      workingSince:
        state.phase === "working" || state.phase === "needsYou"
          ? since
          : undefined,
      tasksDone: tasks,
      hat: 0,
    }),
    [state, tasks, since]
  )

  useEffect(() => {
    shelf.setAgents(hidden ? [] : [agent])
  }, [shelf, agent, hidden])

  return (
    <div className="picker">
      {children}
      <div className="picker-well">
        <div className="well">
          <div ref={frameRef} className="w-full">
            <div ref={boxRef} className="relative mx-auto h-[340px] lg:h-[374px]">
              <div
                ref={mountRef}
                className="absolute top-0 left-0 origin-top-left"
              />
            </div>
          </div>
        </div>
      </div>

      <div className="picker-controls grid gap-8">
        <div className="grid gap-4">
          <ToggleGroup
            value={[stateId]}
            onValueChange={(v) => {
              if (!v.length) return
              setStateId(String(v[0]))
              setSince(Date.now())
              setHidden(false)
            }}
            aria-label="What the agent is doing"
            className="grid max-w-md grid-cols-3"
          >
            {STATES.map((s) => (
              <ToggleGroupItem
                key={s.id}
                value={s.id}
                size="sm"
                className="px-2"
              >
                {s.label}
              </ToggleGroupItem>
            ))}
          </ToggleGroup>
          <p className="state-says" aria-live="polite">
            {hidden
              ? "Hidden from the shelf. Pick a state to bring it back."
              : state.says}
          </p>
        </div>

        <Slider
          value={[tasks]}
          onValueChange={(v) => setTasks(Array.isArray(v) ? v[0] : v)}
          min={0}
          max={12}
          thumbLabel="Tasks finished"
          className="max-w-sm"
        >
          <SliderLabel className="font-bold">Tasks finished</SliderLabel>
          <SliderValue className="font-bold tabular-nums" />
        </Slider>
        <p className="-mt-5 text-base text-muted-foreground">
          The plant grows at 1, 3 and 6 finished tasks, and flowers at 10.
        </p>
      </div>
    </div>
  )
}
