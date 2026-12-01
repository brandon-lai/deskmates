import type { AgentDetail, AgentView, DetailStep, Kind, Phase, Provider } from "./types";

interface Step {
  ms: number;
  phase: Phase;
  kind?: Kind;
  act?: string;
  plain?: string;
  reason?: "permission" | "question";
  /** Index of the plan step in progress from here on; past the end means all done. */
  plan?: number;
  /** What it's thinking from here on. */
  thought?: string;
  /** The thought is something it wrote, not its reasoning. */
  said?: boolean;
  summary?: string;
}

interface Script {
  provider: Provider;
  project: string;
  path: string;
  tasks: number;
  title?: string;
  task: string;
  plan: string[];
  steps: Step[];
}

type Extra = Pick<Step, "plan" | "thought" | "said" | "summary">;

const w = (ms: number, kind: Kind, act: string, plain: string, extra: Extra = {}): Step => ({
  ms,
  phase: "working",
  kind,
  act,
  plain,
  ...extra,
});

/** Scripted sessions for the landing page and the app's "Show Demo Robots". */
export const SCRIPTS: Script[] = [
  {
    provider: "claude",
    project: "storefront",
    path: "~/code/storefront",
    tasks: 2,
    title: "Discount codes at checkout",
    task: "Add discount codes to checkout. Apply them before tax, and make sure the order summary shows what was saved.",
    plan: ["Read the cart and checkout flow", "Add a discount field to the cart", "Apply the code before tax", "Run the tests", "Push the branch"],
    steps: [
      w(5200, "typing", "editing cart.tsx", "editing a file", {
        plan: 1,
        said: true,
        thought: "The cart already adds up its lines in one place, so the discount can hang off that total.",
        summary: "It's adding a discount field to the cart, step 2 of 5. Next it wires the code into checkout.",
      }),
      w(3400, "reading", "reading checkout.ts", "reading a file", {
        plan: 2,
        thought: "Tax is worked out per line in checkout.ts. If the discount comes off after that, the customer pays tax on money they never spend.",
        summary: "It's reading checkout.ts to find where tax is added, so the discount can come off first.",
      }),
      w(4200, "typing", "editing checkout.ts", "editing a file", {
        thought: "Moving the discount ahead of the tax step, and spreading it across the lines so each line's tax stays right.",
        summary: "It's changing checkout so the discount comes off before tax, step 3 of 5.",
      }),
      w(3800, "running", "running npm test", "running a command", {
        plan: 3,
        said: true,
        thought: "Running the checkout tests, with two new ones for a code that brings the order to zero.",
        summary: "It's running the tests, including two new ones for discount codes.",
      }),
      {
        ms: 7000,
        phase: "needsYou",
        reason: "permission",
        act: "run git push",
        plain: "run a command",
        plan: 4,
        summary: "The tests pass. It wants your OK to push the branch.",
      },
      w(2400, "running", "running git push", "running a command", { summary: "It's pushing the branch." }),
      {
        ms: 6000,
        phase: "done",
        plan: 5,
        said: true,
        thought: "Discount codes work at checkout. They come off before tax, the order summary shows the saving, 48 tests pass and the branch is pushed.",
        summary: "Finished. Discount codes come off before tax, and the branch is pushed.",
      },
      { ms: 6000, phase: "idle", summary: "Waiting for its next task." },
    ],
  },
  {
    provider: "codex",
    project: "tidepool",
    path: "~/code/tidepool",
    tasks: 9,
    task: "Sync hammers the server after an outage. Make the retry back off, and respect Retry-After.",
    plan: ["Read the sync loop", "Find where Retry-After is read", "Add backoff with jitter", "Build and test"],
    steps: [
      w(4200, "thinking", "thinking", "thinking", {
        plan: 0,
        thought: "Every client retries on a fixed 500 ms loop, so after an outage they all come back in the same second.",
        summary: "It's working out why every client retries at once after an outage.",
      }),
      w(5200, "running", "running cargo build", "running a command", {
        said: true,
        thought: "Building first, so I know the project compiles before I touch the retry.",
        summary: "It's building the project for a clean baseline before changing the retry.",
      }),
      w(3600, "reading", "searching for retry_after", "searching the code", {
        plan: 1,
        thought: "The header is read in http.rs, but the value is dropped before it reaches the sync loop.",
        summary: "It's searching for where Retry-After gets lost, step 2 of 4.",
      }),
      w(4600, "typing", "patching sync.rs", "editing a file", {
        plan: 2,
        thought: "Doubling the wait up to a 60 s cap with full jitter, and letting Retry-After win when the server sends one.",
        summary: "It's adding backoff with jitter to sync.rs, step 3 of 4.",
      }),
      {
        ms: 7000,
        phase: "done",
        plan: 4,
        said: true,
        thought: "Sync now backs off from 1 s to 60 s with jitter, and waits as long as Retry-After asks. All 112 tests pass.",
        summary: "Finished. Sync backs off with jitter and respects Retry-After.",
      },
      { ms: 5000, phase: "idle", summary: "Waiting for its next task." },
      { ms: 9000, phase: "asleep", summary: "Asleep. It wakes up when you give it a task." },
    ],
  },
  {
    provider: "copilot",
    project: "field-notes",
    path: "~/code/field-notes",
    tasks: 5,
    title: "March field notes post",
    task: "Turn my March notes into a blog post. Keep it short, and pull the best two photos from the notes folder.",
    plan: ["Read the March notes and photos", "Check the blog's post format", "Draft the post", "Pick a title with you"],
    steps: [
      w(6000, "delegating", "running 2 helpers", "running helpers", {
        plan: 0,
        thought: "Sending one helper through the notes and one through the photos, so both get read at once.",
        summary: "Two helpers are reading the March notes and the photos at the same time.",
      }),
      w(3200, "reading", "reading README.md", "reading a file", {
        plan: 1,
        said: true,
        thought: "The README says every post needs a one-line summary and alt text on each image.",
        summary: "It's checking how the blog wants posts laid out.",
      }),
      w(5000, "typing", "editing post.md", "editing a file", {
        plan: 2,
        thought: "Opening with the heron at the weir, since that's the photo the notes keep coming back to.",
        summary: "It's drafting the post around the heron photo, step 3 of 4.",
      }),
      {
        ms: 6500,
        phase: "needsYou",
        reason: "question",
        plan: 3,
        said: true,
        thought: "Two titles fit: “The heron at the weir” or “March, mostly mud”. Which do you prefer?",
        summary: "It's asking you to pick between two titles.",
      },
      w(3200, "typing", "editing post.md", "editing a file", {
        said: false,
        thought: "Going with “The heron at the weir” and moving the mud to the second paragraph.",
        summary: "It's putting your title on the post.",
      }),
      {
        ms: 6000,
        phase: "done",
        plan: 4,
        said: true,
        thought: "The post is in post.md: about 600 words, with the heron and the flooded path as its two photos.",
        summary: "Finished. The draft is in post.md with two photos.",
      },
      w(3000, "thinking", "thinking", "thinking", {
        thought: "Rereading the photo captions to check they make sense without the post around them.",
        summary: "It's rereading the photo captions.",
      }),
    ],
  },
  {
    provider: "claude",
    project: "atlas",
    path: "~/code/atlas",
    tasks: 0,
    title: "Sharper map tiles at high zoom",
    task: "The map goes blurry past zoom 16. Load the high-resolution tiles there.",
    plan: ["Find where tiles are chosen", "Load 512 px tiles past zoom 16", "Check the cache still fits"],
    steps: [
      w(3600, "reading", "reading map.ts", "reading a file", {
        plan: 0,
        said: true,
        thought: "Tiles are picked in map.ts from a fixed list of zoom levels that stops at 16.",
        summary: "It's reading map.ts to see how tiles are chosen.",
      }),
      w(4800, "typing", "editing tiles.ts", "editing a file", {
        plan: 1,
        thought: "Past zoom 16 it can ask for the 512 px set instead of stretching the 256 px one.",
        summary: "It's switching to 512 px tiles past zoom 16, step 2 of 3.",
      }),
      w(4000, "thinking", "thinking", "thinking", {
        plan: 2,
        thought: "Each big tile takes four times the memory. The cache counts tiles, not bytes, so it could grow fourfold at high zoom.",
        summary: "It's weighing whether the tile cache needs a size limit in bytes.",
      }),
      {
        ms: 6000,
        phase: "done",
        plan: 3,
        said: true,
        thought: "Zoom 17 and up now load 512 px tiles, and the cache is capped at 64 MB instead of 256 tiles.",
        summary: "Finished. High zoom loads sharp tiles, and the cache has a 64 MB cap.",
      },
      { ms: 8000, phase: "idle", summary: "Waiting for its next task." },
    ],
  },
  {
    provider: "codex",
    project: "pocket-api",
    path: "~/code/pocket-api",
    tasks: 1,
    task: "The login test fails about one run in ten. Find out why and fix it.",
    plan: ["Catch the failure", "Fix the race", "Run the whole suite"],
    steps: [
      w(4600, "running", "running pytest", "running a command", {
        plan: 0,
        thought: "Running the auth tests 20 times in a row to catch the failure in the act.",
        summary: "It's running the tests over and over to catch the flaky one.",
      }),
      w(4200, "typing", "patching auth.py", "editing a file", {
        plan: 1,
        thought: "The token's expiry is checked against the clock twice, and a second can tick over between the two.",
        summary: "It's fixing a timing race in auth.py, step 2 of 3.",
      }),
      {
        ms: 6000,
        phase: "needsYou",
        reason: "permission",
        act: "run pytest",
        plain: "run a command",
        plan: 2,
        summary: "It wants your OK to run the whole test suite.",
      },
      w(3000, "running", "running pytest", "running a command", { summary: "It's running the whole test suite." }),
      {
        ms: 6000,
        phase: "done",
        plan: 3,
        said: true,
        thought: "Fixed: the expiry is read once per request. The login test passed 200 runs in a row.",
        summary: "Finished. The login test passed 200 runs in a row.",
      },
    ],
  },
  {
    provider: "copilot",
    project: "dotfiles",
    path: "~/dotfiles",
    tasks: 3,
    title: "Git branch in the prompt",
    task: "Make my shell prompt show the current git branch.",
    plan: ["Find where the prompt is set", "Add the branch to it"],
    steps: [
      w(4000, "reading", "reading .zshrc", "reading a file", {
        plan: 0,
        said: true,
        thought: "Your prompt is set near the bottom of .zshrc, after the plugins load.",
        summary: "It's reading .zshrc to find where the prompt is set.",
      }),
      w(3600, "typing", "editing .zshrc", "editing a file", {
        plan: 1,
        thought: "Using zsh's built-in vcs_info, so the prompt needs no extra plugin.",
        summary: "It's adding the git branch to your prompt.",
      }),
      {
        ms: 6000,
        phase: "done",
        plan: 2,
        said: true,
        thought: "Your prompt now shows the branch in brackets. Open a new terminal tab to see it.",
        summary: "Finished. Your prompt shows the git branch.",
      },
      { ms: 6000, phase: "idle", summary: "Waiting for its next task." },
      { ms: 9000, phase: "asleep", summary: "Asleep. It wakes up when you give it a task." },
    ],
  },
];

interface Live {
  script: number;
  step: number;
  view: AgentView;
  timer?: number;
  /** What the card shows, carried from step to step. */
  plan: number;
  thought?: { text: string; at: number; said: boolean };
  summary?: string;
  history: DetailStep[];
}

export interface Demo {
  start(): void;
  stop(): void;
  /** Adds the next scripted agent. Returns false when all six are out. */
  add(): boolean;
  remove(id: string): void;
  count(): number;
  agents(): AgentView[];
  /** The card for a scripted agent. */
  detail(id: string): AgentDetail | null;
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
    if (l.step === 0) {
      l.history = [];
      l.thought = undefined;
    }
    if (st.plan !== undefined) l.plan = st.plan;
    if (st.thought) l.thought = { text: st.thought, at: now, said: !!st.said };
    if (st.summary) l.summary = st.summary;
    if (st.phase === "working" && st.act && st.kind && l.history[0]?.text !== st.act) {
      l.history.unshift({ text: st.act, plain: st.plain ?? st.act, kind: st.kind, at: now });
      l.history.length = Math.min(l.history.length, 6);
    }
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
    const l: Live = { script, step: startAt[script] ?? 0, view: undefined as unknown as AgentView, plan: 0, history: [] };
    // Starting part-way through: replay the earlier steps so the card has a past.
    const t = Date.now();
    const first = l.step;
    for (let i = 0; i <= first; i++) {
      l.step = i;
      apply(l, t - (first - i) * 4000);
    }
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
    detail(id) {
      const l = live.find((x) => x.view.id === id);
      if (!l) return null;
      const s = SCRIPTS[l.script];
      return {
        id,
        title: s.title,
        task: s.task,
        plan: s.plan.map((text, i) => ({
          id: String(i),
          text,
          status: i < l.plan ? "done" : i === l.plan ? "active" : "pending",
        })),
        thought: l.thought?.text,
        thoughtAt: l.thought?.at,
        thoughtKind: l.thought ? (l.thought.said ? "said" : "reasoning") : undefined,
        steps: l.history,
        summary: l.summary,
      };
    },
  };
}
