import { plantStage, plantSvg, roomSvg } from "./room";
import { HATS, PROVIDER_NAME, type AgentView, type ShelfOptions } from "./types";

export interface ShelfHost {
  host: "mac" | "web";
  /**
   * A robot was clicked. The host opens its card. `anchor` is the cubby's
   * box in the page's coordinates, for a card that points at it.
   */
  onSelect?: (id: string, anchor: DOMRect) => void;
  /** Accessible name for the whole shelf. */
  label?: string;
}

export interface Shelf {
  setAgents(agents: AgentView[]): void;
  setOptions(options: Partial<ShelfOptions>): void;
  /** Marks the robot whose card is open, or none. */
  setSelected(id: string | null): void;
  /** The cubby button for an agent, to return focus to when its card closes. */
  buttonFor(id: string): HTMLButtonElement | null;
  /** The hat colour index a robot wears on this shelf. */
  hatOf(id: string): number;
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

export function sentenceFor(a: AgentView, showFileNames: boolean): string {
  const caption = captionFor(a, showFileNames);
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

export function timeFor(a: AgentView, now: number): string {
  if ((a.phase === "working" || a.phase === "needsYou") && a.workingSince) return `Working ${formatSpan(now - a.workingSince)}`;
  const span = formatSpan(now - a.phaseSince);
  if (a.phase === "done") return now - a.phaseSince < 5000 ? "Done just now" : `Done ${span} ago`;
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
  tape: HTMLElement;
  caption: HTMLElement;
  plant: SVGGElement;
  stage: number;
  agent?: AgentView;
}

/** The hat colour pair a robot wears, as CSS custom properties. */
export function hatStyle(el: HTMLElement, hat: number) {
  el.style.setProperty("--hat", `var(--dm-hat-${HATS[hat % HATS.length]})`);
  el.style.setProperty("--hat2", `var(--dm-hat-${HATS[(hat + 2) % HATS.length]})`);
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

  function makeCubby(a: AgentView): Cubby {
    const root = document.createElement("div");
    root.className = "dm-cubby";
    root.dataset.selected = "false";
    root.style.setProperty("--tilt", `${((hash(a.id) % 30) - 15) / 10}deg`);
    root.innerHTML = `<div class="dm-card">
<button type="button" class="dm-front" aria-haspopup="dialog" aria-expanded="false"><span class="dm-recess">${roomSvg()}</span><span class="dm-tape"></span><span class="dm-caption"></span></button>
</div>`;
    const q = <T extends Element>(s: string) => root.querySelector(s) as T;
    const c: Cubby = {
      root,
      front: q<HTMLButtonElement>(".dm-front"),
      tape: q<HTMLElement>(".dm-tape"),
      caption: q<HTMLElement>(".dm-caption"),
      plant: q<SVGGElement>(".dm-plant"),
      stage: -1,
    };
    c.front.addEventListener("click", () => {
      if (c.agent) host.onSelect?.(c.agent.id, c.front.querySelector(".dm-recess")!.getBoundingClientRect());
    });
    return c;
  }

  function update(c: Cubby, a: AgentView) {
    const prev = c.agent;
    c.agent = a;
    const r = c.root;
    r.dataset.phase = a.phase;
    r.dataset.kind = a.phase === "working" ? (a.kind ?? "thinking") : "";
    r.dataset.provider = a.provider;
    hatStyle(r, hatFor(a));
    if (!prev || prev.project !== a.project) c.tape.textContent = a.project;
    const caption = captionFor(a, options.showFileNames);
    if (c.caption.textContent !== caption) c.caption.textContent = caption;
    c.front.setAttribute("aria-label", `${a.project}, ${PROVIDER_NAME[a.provider]}: ${caption}. Show details`);
    const stage = plantStage(a.tasksDone);
    if (stage !== c.stage) {
      c.plant.innerHTML = plantSvg(stage, c.stage);
      c.stage = stage;
    }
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

  let selected: string | null = null;
  function markSelected() {
    for (const [id, c] of cubbies) {
      const on = id === selected;
      c.root.dataset.selected = String(on);
      c.front.setAttribute("aria-expanded", String(on));
    }
  }

  const api: Shelf = {
    element: shelf,
    setAgents(next) {
      agents = next;
      render();
      markSelected();
    },
    setOptions(next) {
      options = { ...options, ...next };
      shelf.dataset.theme = options.theme;
      shelf.toggleAttribute("data-paused", options.paused);
      render();
    },
    setSelected(id) {
      selected = id;
      markSelected();
    },
    buttonFor(id) {
      return cubbies.get(id)?.front ?? null;
    },
    hatOf(id) {
      const a = agents.find((x) => x.id === id);
      return a ? hatFor(a) : 0;
    },
    destroy() {
      shelf.remove();
    },
  };
  render();
  return api;
}
