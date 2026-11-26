import type { AgentView, Kind, Phase, Provider } from "./types";

interface Step {
  ms: number;
  phase: Phase;
  kind?: Kind;
  act?: string;
  plain?: string;
  reason?: "permission" | "question";
}

interface Script {
  provider: Provider;
  project: string;
  path: string;
  tasks: number;
  steps: Step[];
}

const w = (ms: number, kind: Kind, act: string, plain: string): Step => ({ ms, phase: "working", kind, act, plain });

/** Scripted sessions for the landing page and the app's "Show Demo Agents". */
export const SCRIPTS: Script[] = [
  {
    provider: "claude",
    project: "storefront",
    path: "~/code/storefront",
    tasks: 2,
    steps: [
      w(5200, "typing", "editing cart.tsx", "editing a file"),
      w(3400, "reading", "reading checkout.ts", "reading a file"),
      w(4200, "typing", "editing checkout.ts", "editing a file"),
      w(3800, "running", "running npm test", "running a command"),
      { ms: 7000, phase: "needsYou", reason: "permission", act: "run git push", plain: "run a command" },
      w(2400, "running", "running git push", "running a command"),
      { ms: 6000, phase: "done" },
      { ms: 6000, phase: "idle" },
    ],
  },
  {
    provider: "codex",
    project: "tidepool",
    path: "~/code/tidepool",
    tasks: 9,
    steps: [
      w(4200, "thinking", "thinking", "thinking"),
      w(5200, "running", "running cargo build", "running a command"),
      w(3600, "reading", "searching for retry_after", "searching the code"),
      w(4600, "typing", "patching sync.rs", "editing a file"),
      { ms: 7000, phase: "done" },
      { ms: 5000, phase: "idle" },
      { ms: 9000, phase: "asleep" },
    ],
  },
  {
    provider: "copilot",
    project: "field-notes",
    path: "~/code/field-notes",
    tasks: 5,
    steps: [
      w(6000, "delegating", "running 2 helpers", "running helpers"),
      w(3200, "reading", "reading README.md", "reading a file"),
      w(5000, "typing", "editing post.md", "editing a file"),
      { ms: 6500, phase: "needsYou", reason: "question" },
      w(3200, "typing", "editing post.md", "editing a file"),
      { ms: 6000, phase: "done" },
      w(3000, "thinking", "thinking", "thinking"),
    ],
  },
  {
    provider: "claude",
    project: "atlas",
    path: "~/code/atlas",
    tasks: 0,
    steps: [
      w(3600, "reading", "reading map.ts", "reading a file"),
      w(4800, "typing", "editing tiles.ts", "editing a file"),
      w(4000, "thinking", "thinking", "thinking"),
      { ms: 6000, phase: "done" },
      { ms: 8000, phase: "idle" },
    ],
  },
  {
    provider: "codex",
    project: "pocket-api",
    path: "~/code/pocket-api",
    tasks: 1,
    steps: [
      w(4600, "running", "running pytest", "running a command"),
      w(4200, "typing", "patching auth.py", "editing a file"),
      { ms: 6000, phase: "needsYou", reason: "permission", act: "run pytest", plain: "run a command" },
      w(3000, "running", "running pytest", "running a command"),
      { ms: 6000, phase: "done" },
    ],
  },
  {
    provider: "copilot",
    project: "dotfiles",
    path: "~/dotfiles",
    tasks: 3,
    steps: [
      w(4000, "reading", "reading .zshrc", "reading a file"),
      w(3600, "typing", "editing .zshrc", "editing a file"),
      { ms: 6000, phase: "done" },
      { ms: 6000, phase: "idle" },
      { ms: 9000, phase: "asleep" },
    ],
  },
];

interface Live {
  script: number;
  step: number;
  view: AgentView;
  timer?: number;
}

export interface Demo {
  start(): void;
  stop(): void;
  /** Adds the next scripted agent. Returns false when all six are out. */
  add(): boolean;
  remove(id: string): void;
  count(): number;
  agents(): AgentView[];
}

/**
 * Plays the scripts. The first agents start part-way through their scripts so
 * the shelf opens with a mix of states rather than everyone typing.
 */
export function createDemo(
  onChange: (agents: AgentView[]) => void,
  initial: number | readonly number[] = 3,
  prefix = "demo"
): Demo {
  const live: Live[] = [];
  let running = false;
  const startAt = [0, 0, 3, 0, 0, 0];

  function apply(l: Live, now: number) {
    const s = SCRIPTS[l.script];
    const st = s.steps[l.step];
    const prev = l.view;
    const turnContinues = prev && (prev.phase === "working" || prev.phase === "needsYou");
    const working = st.phase === "working" || st.phase === "needsYou";
    l.view = {
      id: `${prefix}-${l.script}`,
      provider: s.provider,
      project: s.project,
      path: s.path,
      phase: st.phase,
      kind: st.kind,
      activity: st.act,
      activityPlain: st.plain,
      reason: st.reason,
      phaseSince: now,
      workingSince: working ? (turnContinues && prev.workingSince ? prev.workingSince : now) : undefined,
      tasksDone: (prev?.tasksDone ?? s.tasks) + (st.phase === "done" && prev ? 1 : 0),
      hat: l.script,
    };
  }

  function schedule(l: Live) {
    const st = SCRIPTS[l.script].steps[l.step];
    l.timer = window.setTimeout(() => {
      l.step = (l.step + 1) % SCRIPTS[l.script].steps.length;
      apply(l, Date.now());
      emit();
      if (running) schedule(l);
    }, st.ms);
  }

  const emit = () => onChange(live.map((l) => l.view));

  function spawn(script: number) {
    const l: Live = { script, step: startAt[script] ?? 0, view: undefined as unknown as AgentView };
    apply(l, Date.now());
    live.push(l);
    if (running) schedule(l);
  }

  const cast = typeof initial === "number" ? SCRIPTS.map((_, i) => i).slice(0, initial) : initial;
  for (const i of cast) if (i < SCRIPTS.length) spawn(i);

  return {
    start() {
      if (running) return;
      running = true;
      for (const l of live) schedule(l);
      emit();
    },
    stop() {
      running = false;
      for (const l of live) window.clearTimeout(l.timer);
    },
    add() {
      const used = new Set(live.map((l) => l.script));
      const next = SCRIPTS.findIndex((_, i) => !used.has(i));
      if (next < 0) return false;
      spawn(next);
      emit();
      return true;
    },
    remove(id) {
      const i = live.findIndex((l) => l.view.id === id);
      if (i < 0) return;
      window.clearTimeout(live[i].timer);
      live.splice(i, 1);
      emit();
    },
    count: () => live.length,
    agents: () => live.map((l) => l.view),
  };
}
