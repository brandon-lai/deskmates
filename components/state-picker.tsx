"use client"

import { useEffect, useMemo, useState, type ReactNode } from "react"

import type { AgentDetail, AgentView, Kind, Phase } from "@/scene/types"
import { SCRIPTS } from "@/scene/demo"
import { AgentCardDialog } from "@/components/agent-card-dialog"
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
  /** The card: which plan step is current, and what it's thinking. */
  plan: number
  thought?: string
  said?: boolean
  summary: string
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
    plan: 1,
    said: true,
    thought:
      "The cart already adds up its lines in one place, so the discount can hang off that total.",
    summary:
      "It's adding a discount field to the cart, step 2 of 5. Next it wires the code into checkout.",
  },
  {
    id: "reading",
    label: "Reading",
    phase: "working",
    kind: "reading",
    act: "reading README.md",
    plain: "reading a file",
    says: "Leans in while a page scrolls past.",
    plan: 2,
    thought:
      "Tax is worked out per line in checkout.ts. If the discount comes off after that, the customer pays tax on money they never spend.",
    summary:
      "It's reading checkout.ts to find where tax is added, so the discount can come off first.",
  },
  {
    id: "running",
    label: "Running",
    phase: "working",
    kind: "running",
    act: "running npm test",
    plain: "running a command",
    says: "Sits back and watches a command run.",
    plan: 3,
    said: true,
    thought:
      "Running the checkout tests, with two new ones for a code that brings the order to zero.",
    summary:
      "It's running the tests, including two new ones for discount codes.",
  },
  {
    id: "thinking",
    label: "Thinking",
    phase: "working",
    kind: "thinking",
    act: "thinking",
    plain: "thinking",
    says: "Eyes up, with a thought bubble.",
    plan: 2,
    thought:
      "Should the discount be spread across every line, or taken off the total? Spreading it keeps each line's tax right.",
    summary:
      "It's working out how to take the discount off before tax without breaking each line's tax.",
  },
  {
    id: "helpers",
    label: "Helpers",
    phase: "working",
    kind: "delegating",
    act: "running 2 helpers",
    plain: "running helpers",
    says: "Sends out a helper, who hops about beside the desk.",
    plan: 0,
    thought:
      "Sending one helper through the cart and one through checkout, so both get read at once.",
    summary:
      "Two helpers are reading the cart and checkout code at the same time.",
  },
  {
    id: "needsYou",
    label: "Needs you",
    phase: "needsYou",
    reason: "permission",
    act: "run git push",
    plain: "run a command",
    says: "Stands up, looks out of the screen and waves until you answer.",
    plan: 4,
    said: true,
    thought: "All 48 tests pass. The branch is ready to push.",
    summary: "It's waiting for your OK to run git push.",
  },
  {
    id: "done",
    label: "Done",
    phase: "done",
    says: "Arms up, two hops and a check on the monitor.",
    plan: 5,
    said: true,
    thought:
      "Discount codes work at checkout. They come off before tax, the order summary shows the saving, 48 tests pass and the branch is pushed.",
    summary: "Just finished. All 5 steps are done.",
  },
  {
    id: "idle",
    label: "Idle",
    phase: "idle",
    says: "Sits back and swings its legs while the mug steams.",
    plan: 5,
    said: true,
    thought:
      "Discount codes work at checkout. They come off before tax, the order summary shows the saving, 48 tests pass and the branch is pushed.",
    summary: "Waiting for its next task.",
  },
  {
    id: "asleep",
    label: "Asleep",
    phase: "asleep",
    says: "After 10 minutes with nothing to do, it nods off.",
    plan: 5,
    said: true,
    thought:
      "Discount codes work at checkout. They come off before tax, the order summary shows the saving, 48 tests pass and the branch is pushed.",
    summary: "Asleep. It wakes up when you give it a task.",
  },
]

export function StatePicker({ children }: { children?: ReactNode }) {
  const [stateId, setStateId] = useState("needsYou")
  const [tasks, setTasks] = useState(4)
  const [hidden, setHidden] = useState(false)
  const [open, setOpen] = useState(false)
  // When the state last changed, so the card's "Working 12s" counts from the pick.
  const [since, setSince] = useState(() => Date.now())
  const state = STATES.find((s) => s.id === stateId) ?? STATES[5]
  const { frameRef, boxRef, mountRef, shelf } = useFittedShelf({
    label: "One deskmate",
    min: 1,
    max: 2,
    onSelect: () => setOpen((o) => !o),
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

  // The storefront script's task and plan, at the step this state shows.
  const detail = useMemo<AgentDetail>(() => {
    const script = SCRIPTS[0]
    const history = script.steps
      .filter((s) => s.phase === "working" && s.act)
      .slice(0, Math.max(1, state.plan))
      .reverse()
      .map((s, i) => ({
        text: s.act!,
        plain: s.plain ?? s.act!,
        kind: s.kind ?? "thinking",
        at: since - (i + 1) * 40_000,
      }))
    return {
      id: "picker",
      title: script.title,
      task: script.task,
      plan: script.plan.map((text, i) => ({
        id: String(i),
        text,
        status:
          i < state.plan ? "done" : i === state.plan ? "active" : "pending",
      })),
      thought: state.thought,
      thoughtAt: state.thought ? since - 8_000 : undefined,
      thoughtKind: state.thought
        ? state.said
          ? "said"
          : "reasoning"
        : undefined,
      steps: history,
      summary: state.summary,
    }
  }, [state, since])

  useEffect(() => {
    shelf.setAgents(hidden ? [] : [agent])
  }, [shelf, agent, hidden])

  useEffect(() => {
    shelf.setSelected(open ? "picker" : null)
  }, [shelf, open])

  return (
    <div className="picker">
      {children}
      <div className="picker-well">
        <div className="well">
          <div ref={frameRef} className="w-full">
            <div
              ref={boxRef}
              className="relative mx-auto h-[340px] lg:h-[374px]"
            >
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
          <p className="text-base text-muted-foreground">
            Click the robot to open its card.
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
      <AgentCardDialog
        card={open && !hidden ? { agent, detail, hat: 0 } : null}
        theme="day"
        returnFocus={() => shelf.buttonFor("picker")}
        onClose={() => setOpen(false)}
        onHide={() => {
          setOpen(false)
          setHidden(true)
        }}
      />
    </div>
  )
}
