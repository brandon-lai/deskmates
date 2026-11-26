import { plantStage, plantSvg, roomSvg } from "./room";
import { HATS, PROVIDER_NAME, type AgentView, type ShelfAction, type ShelfOptions } from "./types";

export interface ShelfHost {
  host: "mac" | "web";
  onAction?: (action: ShelfAction) => void;
  /** Accessible name for the whole shelf. */
  label?: string;
}

export interface Shelf {
  setAgents(agents: AgentView[]): void;
  setOptions(options: Partial<ShelfOptions>): void;
  /** Flips every open card back. */
  closeCards(): void;
  destroy(): void;
  readonly element: HTMLElement;
}

const DEFAULTS: ShelfOptions = {
  theme: "day",
  showFileNames: true,
  paused: false,
  maxCubbies: 6,
  emptyCaption: "Start Claude Code, Codex or Copilot CLI",
};
const AUTO_FLIP_BACK_MS = 12_000;

export function formatSpan(ms: number): string {
  const s = Math.max(0, Math.round(ms / 1000));
  if (s < 60) return `${s}s`;
  const m = Math.floor(s / 60);
  if (m < 60) return `${m}m`;
  const h = Math.floor(m / 60);
  return m % 60 ? `${h}h ${m % 60}m` : `${h}h`;
}

/** The front caption: verb-first, lower case. */
export function captionFor(a: AgentView, showFileNames: boolean): string {
  if (a.phase === "needsYou") return a.reason === "question" ? "has a question" : "needs your OK";
  if (a.phase === "working") {
    const text = showFileNames ? a.activity || a.activityPlain : a.activityPlain || a.activity;
    return text || (a.kind === "thinking" ? "thinking" : "working");
  }
  if (a.phase === "done") return "finished a task";
  if (a.phase === "idle") return "waiting for a task";
  return "asleep";
}

function sentenceFor(a: AgentView, caption: string, showFileNames: boolean): string {
  if (a.phase === "needsYou") {
    if (a.reason === "question") return "Asking you a question in its terminal.";
    const want = showFileNames ? a.activity || a.activityPlain : a.activityPlain || a.activity;
    return want ? `Waiting for your OK to ${want}.` : "Waiting for your OK in its terminal.";
  }
  if (a.phase === "asleep") return "Asleep. It wakes up when you give it a task.";
  if (a.phase === "idle") return "Waiting for its next task.";
  if (a.phase === "done") return "Finished a task.";
  return caption.charAt(0).toUpperCase() + caption.slice(1) + ".";
}

function timeFor(a: AgentView, now: number): string {
  if ((a.phase === "working" || a.phase === "needsYou") && a.workingSince) return `Working ${formatSpan(now - a.workingSince)}`;
  const span = formatSpan(now - a.phaseSince);
  if (a.phase === "done") return `Done ${span} ago`;
  if (a.phase === "idle") return `Idle ${span}`;
  if (a.phase === "asleep") return `Asleep ${span}`;
  return `Working ${span}`;
}

function hash(s: string): number {
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619);
  return h >>> 0;
}

interface Cubby {
  root: HTMLElement;
  front: HTMLButtonElement;
  back: HTMLElement;
  tape: HTMLElement;
  caption: HTMLElement;
  plant: SVGGElement;
  who: HTMLElement;
  path: HTMLElement;
  status: HTMLElement;
  time: HTMLElement;
  tasks: HTMLElement;
  stage: number;
  agent?: AgentView;
  flipTimer?: number;
}

export function createShelf(mount: HTMLElement, host: ShelfHost): Shelf {
  let options: ShelfOptions = { ...DEFAULTS };
  let agents: AgentView[] = [];
  const cubbies = new Map<string, Cubby>();
  const hats = new Map<string, number>();

  const shelf = document.createElement("div");
  shelf.className = "dm-shelf";
  shelf.dataset.host = host.host;
  shelf.dataset.theme = options.theme;
  shelf.setAttribute("role", "group");
  shelf.setAttribute("aria-label", host.label ?? "Agent shelf");
  const row = document.createElement("div");
  row.className = "dm-row";
  shelf.append(row);
  mount.append(shelf);

  const more = document.createElement("div");
  more.className = "dm-more";

  const empty = document.createElement("div");
  empty.className = "dm-cubby dm-empty";
  empty.dataset.phase = "asleep";
  empty.innerHTML = `<div class="dm-card"><div class="dm-front"><span class="dm-recess">${roomSvg()}</span><span class="dm-tape">Empty desk</span><span class="dm-caption"></span></div></div>`;
  empty.querySelector<SVGGElement>(".dm-plant")!.innerHTML = plantSvg(0, -1);
  const emptyCaption = empty.querySelector<HTMLElement>(".dm-caption")!;

  function hatFor(a: AgentView): number {
    if (typeof a.hat === "number") return a.hat % HATS.length;
    const known = hats.get(a.id);
    if (known !== undefined) return known;
    const used = new Set(agents.filter((x) => hats.has(x.id)).map((x) => hats.get(x.id)));
    let pick = 0;
    while (used.has(pick) && pick < HATS.length) pick++;
    if (pick >= HATS.length) pick = hats.size % HATS.length;
    hats.set(a.id, pick);
    return pick;
  }

  function flip(c: Cubby, open: boolean, focus = true) {
    if (open) for (const other of cubbies.values()) if (other !== c) flip(other, false, false);
    const was = c.root.dataset.flipped === "true";
    if (was === open) return;
    c.root.dataset.flipped = String(open);
    c.front.inert = open;
    c.back.inert = !open;
    c.front.setAttribute("aria-expanded", String(open));
    window.clearTimeout(c.flipTimer);
    if (open) {
      refreshBack(c);
      if (focus) c.back.querySelector<HTMLElement>(".dm-close")?.focus({ preventScroll: true });
      c.flipTimer = window.setTimeout(() => {
        if (!c.back.contains(document.activeElement) || host.host === "mac") flip(c, false, false);
      }, AUTO_FLIP_BACK_MS);
    } else if (focus) {
      c.front.focus({ preventScroll: true });
    }
  }

  function makeCubby(a: AgentView): Cubby {
    const root = document.createElement("div");
    root.className = "dm-cubby";
    root.dataset.flipped = "false";
    root.style.setProperty("--tilt", `${((hash(a.id) % 30) - 15) / 10}deg`);
    root.innerHTML = `<div class="dm-card">
<button type="button" class="dm-front" aria-expanded="false"><span class="dm-recess">${roomSvg()}</span><span class="dm-tape"></span><span class="dm-caption"></span></button>
<div class="dm-back" role="group" inert>
  <button type="button" class="dm-close" aria-label="Flip back"><svg viewBox="0 0 16 16" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8"/></svg></button>
  <p class="dm-b-who"></p>
  <p class="dm-b-path"></p>
  <p class="dm-b-status"></p>
  <p class="dm-b-stats"><span class="dm-b-time"></span><span class="dm-b-tasks"></span></p>
  <div class="dm-b-actions">${host.host === "mac" ? `<button type="button" class="dm-act" data-act="open" aria-label="Open folder in Finder" title="Open folder in Finder">Open</button>` : ""}<button type="button" class="dm-act" data-act="hide" aria-label="Hide from the shelf">Hide</button></div>
</div></div>`;
    const q = <T extends Element>(s: string) => root.querySelector(s) as T;
    const c: Cubby = {
      root,
      front: q<HTMLButtonElement>(".dm-front"),
      back: q<HTMLElement>(".dm-back"),
      tape: q<HTMLElement>(".dm-tape"),
      caption: q<HTMLElement>(".dm-caption"),
      plant: q<SVGGElement>(".dm-plant"),
      who: q<HTMLElement>(".dm-b-who"),
      path: q<HTMLElement>(".dm-b-path"),
      status: q<HTMLElement>(".dm-b-status"),
      time: q<HTMLElement>(".dm-b-time"),
      tasks: q<HTMLElement>(".dm-b-tasks"),
      stage: -1,
    };
    c.front.addEventListener("click", () => flip(c, true));
    c.back.addEventListener("click", (e) => {
      const act = (e.target as Element).closest<HTMLElement>("[data-act]");
      if (act && c.agent) {
        host.onAction?.({ type: act.dataset.act as ShelfAction["type"], id: c.agent.id });
        if (act.dataset.act === "hide") return;
      }
      flip(c, false, (e as PointerEvent).detail === 0);
    });
    c.back.addEventListener("keydown", (e) => {
      if (e.key === "Escape") {
        e.stopPropagation();
        flip(c, false);
      }
    });
    return c;
  }

  function refreshBack(c: Cubby) {
    const a = c.agent;
    if (!a) return;
    const caption = captionFor(a, options.showFileNames);
    c.who.textContent = PROVIDER_NAME[a.provider];
    c.path.textContent = options.showFileNames ? a.path || a.project : a.project;
    c.status.textContent = sentenceFor(a, caption, options.showFileNames);
    c.time.textContent = timeFor(a, Date.now());
    c.tasks.textContent = a.tasksDone === 1 ? "1 task done" : `${a.tasksDone} tasks done`;
  }

  function update(c: Cubby, a: AgentView) {
    const prev = c.agent;
    c.agent = a;
    const r = c.root;
    r.dataset.phase = a.phase;
    r.dataset.kind = a.phase === "working" ? (a.kind ?? "thinking") : "";
    r.dataset.provider = a.provider;
    const hat = hatFor(a);
    r.style.setProperty("--hat", `var(--dm-hat-${HATS[hat]})`);
    r.style.setProperty("--hat2", `var(--dm-hat-${HATS[(hat + 2) % HATS.length]})`);
    if (!prev || prev.project !== a.project) c.tape.textContent = a.project;
    const caption = captionFor(a, options.showFileNames);
    if (c.caption.textContent !== caption) c.caption.textContent = caption;
    c.front.setAttribute("aria-label", `${a.project}, ${PROVIDER_NAME[a.provider]}: ${caption}. Show details`);
    c.back.setAttribute("aria-label", `${a.project} details`);
    const stage = plantStage(a.tasksDone);
    if (stage !== c.stage) {
      c.plant.innerHTML = plantSvg(stage, c.stage);
      c.stage = stage;
    }
    if (r.dataset.flipped === "true") refreshBack(c);
  }

  /**
   * Which agents get a cubby when there are more agents than cubbies. A robot
   * that needs you is never hidden behind the "+N" tile; after those, robots
   * already on the shelf keep their seats so nobody swaps in and out as states
   * change, then the rest fill in by order of arrival.
   */
  function pickVisible(max: number): AgentView[] {
    if (agents.length <= max) return agents;
    const keep = new Set<string>();
    const fill = (list: AgentView[]) => {
      for (const a of list) if (keep.size < max) keep.add(a.id);
    };
    fill(agents.filter((a) => a.phase === "needsYou"));
    fill(agents.filter((a) => cubbies.has(a.id)));
    fill(agents);
    return agents.filter((a) => keep.has(a.id));
  }

  function render() {
    const visible = pickVisible(Math.max(1, options.maxCubbies));
    const hidden = agents.length - visible.length;
    const ids = new Set(visible.map((a) => a.id));
    for (const [id, c] of cubbies) {
      if (!ids.has(id)) {
        window.clearTimeout(c.flipTimer);
        c.root.remove();
        cubbies.delete(id);
        if (!agents.some((a) => a.id === id)) hats.delete(id);
      }
    }
    const order: HTMLElement[] = [];
    for (const a of visible) {
      let c = cubbies.get(a.id);
      if (!c) {
        c = makeCubby(a);
        cubbies.set(a.id, c);
      }
      update(c, a);
      order.push(c.root);
    }
    if (!visible.length) {
      emptyCaption.textContent = options.emptyCaption;
      order.push(empty);
    }
    if (hidden > 0) {
      more.textContent = `+${hidden}`;
      more.setAttribute("aria-label", `${hidden} more ${hidden === 1 ? "agent" : "agents"} not shown`);
      order.push(more);
    }
    const current = Array.from(row.children);
    const same = current.length === order.length && current.every((n, i) => n === order[i]);
    if (!same) {
      for (const n of current) if (!order.includes(n as HTMLElement)) n.remove();
      order.forEach((n, i) => {
        if (row.children[i] !== n) row.insertBefore(n, row.children[i] ?? null);
      });
    }
  }

  const onDocClick = (e: MouseEvent) => {
    if (!(e.target instanceof Node) || !shelf.contains(e.target)) api.closeCards();
  };
  document.addEventListener("click", onDocClick);
  const tick = window.setInterval(() => {
    for (const c of cubbies.values()) if (c.root.dataset.flipped === "true") refreshBack(c);
  }, 5000);

  const api: Shelf = {
    element: shelf,
    setAgents(next) {
      agents = next;
      render();
    },
    setOptions(next) {
      options = { ...options, ...next };
      shelf.dataset.theme = options.theme;
      shelf.toggleAttribute("data-paused", options.paused);
      render();
    },
    closeCards() {
      for (const c of cubbies.values()) flip(c, false, false);
    },
    destroy() {
      document.removeEventListener("click", onDocClick);
      window.clearInterval(tick);
      for (const c of cubbies.values()) window.clearTimeout(c.flipTimer);
      shelf.remove();
    },
  };
  render();
  return api;
}
