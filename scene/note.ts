import { plantStage, plantSvg, roomSvg } from "./room";
import { formatSpan, hatStyle, sentenceFor, timeFor } from "./shelf";
import { PROVIDER_NAME, type AgentDetail, type AgentView, type DetailStep, type PlanItem, type ShelfAction, type Theme } from "./types";

/**
 * The card a robot's click opens: who it is, a one-line summary of what it's
 * doing, what you asked, its plan, its latest thought and its recent steps.
 * The Mac app shows it in its own panel; the site shows it in a dialog.
 */

export interface CardOptions {
  theme: Theme;
  showFileNames: boolean;
}

export interface CardHost {
  host: "mac" | "web";
  onAction?: (action: ShelfAction) => void;
  onClose?: () => void;
}

export interface Card {
  readonly element: HTMLElement;
  /** The heading's id, for a dialog's aria-labelledby. */
  readonly titleId: string;
  set(agent: AgentView, detail: AgentDetail | null, hat: number, options: CardOptions): void;
  destroy(): void;
}

const PLAN_ROWS = 7;
const STEP_ROWS = 5;
let seq = 0;

/** "now", "12s", "3m", "2h 5m". */
export function ago(ms: number): string {
  return ms < 5000 ? "now" : formatSpan(ms);
}

/**
 * Long plans keep the finished steps just before the current one, every step
 * in progress and the next few to do, so the current step is always in view.
 */
export function planWindow(plan: PlanItem[], rows = PLAN_ROWS): { items: PlanItem[]; before: number; after: number } {
  if (plan.length <= rows) return { items: plan, before: 0, after: 0 };
  const firstOpen = plan.findIndex((p) => p.status !== "done");
  const start = firstOpen < 0 ? plan.length - rows : Math.max(0, Math.min(firstOpen - 2, plan.length - rows));
  const items = plan.slice(start, start + rows);
  return { items, before: start, after: plan.length - start - items.length };
}

const GLYPH: Record<DetailStep["kind"], string> = {
  typing: `<path d="M3 5.5h10v6H3zM5 8h.01M7 8h.01M9 8h.01M11 8h.01M6 10h4"/>`,
  reading: `<path d="M4 2.5h6l2.5 2.5v8.5H4zM6.5 7h4M6.5 9.5h4M6.5 12h2.5"/>`,
  running: `<path d="M2.5 3.5h11v9h-11zM5 6.5l2 1.5-2 1.5M8.5 10h2.5"/>`,
  thinking: `<path d="M4.5 8h.01M8 8h.01M11.5 8h.01"/>`,
  delegating: `<path d="M4 6.5a2 2 0 1 0 4 0a2 2 0 1 0-4 0M9.5 7.5a1.5 1.5 0 1 0 3 0a1.5 1.5 0 1 0-3 0M2.5 13c.5-2 2-3 3.5-3s3 1 3.5 3M9.5 12.5c.3-1.3 1.2-2 2-2s1.7.7 2 2"/>`,
};

const CLOSE = `<svg viewBox="0 0 16 16" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8"/></svg>`;

export function createCard(host: CardHost): Card {
  const id = `dm-note-${++seq}`;
  const el = document.createElement("article");
  el.className = "dm-note";
  el.tabIndex = -1;
  el.setAttribute("aria-labelledby", `${id}-title`);
  el.innerHTML = `
<header class="dm-n-head">
  <div class="dm-n-frame" aria-hidden="true"><div class="dm-cubby dm-n-portrait"><span class="dm-recess">${roomSvg()}</span></div></div>
  <div class="dm-n-id">
    <h2 class="dm-tape dm-n-tape" id="${id}-title"></h2>
    <p class="dm-n-title"></p>
    <p class="dm-n-meta"><span class="dm-n-who"></span><span class="dm-n-path"></span></p>
    <p class="dm-n-stats"></p>
  </div>
  <button type="button" class="dm-n-close" aria-label="Close">${CLOSE}</button>
</header>
<div class="dm-n-body">
  <section class="dm-n-now" aria-labelledby="${id}-now">
    <h3 id="${id}-now">Now</h3>
    <p class="dm-n-summary"></p>
    <p class="dm-n-by" hidden>Summarized on this Mac</p>
  </section>
  <section class="dm-n-ask" aria-labelledby="${id}-ask">
    <h3 id="${id}-ask">You asked</h3>
    <div class="dm-n-quote"><p class="dm-n-task dm-n-clamp" id="${id}-task"></p></div>
    <button type="button" class="dm-n-more" aria-expanded="false" aria-controls="${id}-task">Show more</button>
    <p class="dm-n-follow"></p>
  </section>
  <section class="dm-n-plan-s" aria-labelledby="${id}-plan">
    <h3 id="${id}-plan">Plan <span class="dm-n-count"></span></h3>
    <ol class="dm-n-plan"></ol>
  </section>
  <section class="dm-n-think" aria-labelledby="${id}-think">
    <h3 id="${id}-think"><span class="dm-n-think-label">Thinking</span> <span class="dm-n-ago"></span></h3>
    <p class="dm-n-thought dm-n-clamp" id="${id}-thought"></p>
    <button type="button" class="dm-n-more" aria-expanded="false" aria-controls="${id}-thought">Show more</button>
  </section>
  <section class="dm-n-recent" aria-labelledby="${id}-recent">
    <h3 id="${id}-recent">Recent steps</h3>
    <ol class="dm-n-steps"></ol>
  </section>
  <p class="dm-n-private" hidden>File names are off, so the request, the plan and its thinking stay hidden.</p>
</div>
<footer class="dm-n-actions">${host.host === "mac" ? `<button type="button" class="dm-act" data-act="open">Open folder</button>` : ""}<button type="button" class="dm-act" data-act="hide">Hide from shelf</button></footer>`;

  const q = <T extends Element = HTMLElement>(s: string) => el.querySelector(s) as T;
  const portrait = q(".dm-n-portrait");
  const plant = q<SVGGElement>(".dm-plant");
  const tape = q(".dm-n-tape");
  const title = q(".dm-n-title");
  const who = q(".dm-n-who");
  const path = q(".dm-n-path");
  const stats = q(".dm-n-stats");
  const summary = q(".dm-n-summary");
  const by = q(".dm-n-by");
  const now = q(".dm-n-now");
  const ask = q(".dm-n-ask");
  const task = q(".dm-n-task");
  const follow = q(".dm-n-follow");
  const planS = q(".dm-n-plan-s");
  const count = q(".dm-n-count");
  const planList = q(".dm-n-plan");
  const think = q(".dm-n-think");
  const thinkLabel = q(".dm-n-think-label");
  const thinkAgo = q(".dm-n-ago");
  const taskClamp = clampable(task, q<HTMLButtonElement>(".dm-n-ask .dm-n-more"));
  const thoughtClamp = clampable(q(".dm-n-thought"), q<HTMLButtonElement>(".dm-n-think .dm-n-more"));
  const recent = q(".dm-n-recent");
  const steps = q(".dm-n-steps");
  const privateNote = q(".dm-n-private");
  const open = el.querySelector<HTMLButtonElement>("[data-act='open']");

  let agent: AgentView | null = null;
  let detail: AgentDetail | null = null;
  let opts: CardOptions = { theme: "day", showFileNames: true };
  let stage = -1;
  let planKey = "";
  let stepsKey = "";

  const text = (node: Element, value: string) => {
    if (node.textContent !== value) node.textContent = value;
  };

  q(".dm-n-close").addEventListener("click", () => host.onClose?.());
  el.addEventListener("click", (e) => {
    const act = (e.target as Element).closest<HTMLElement>("[data-act]");
    if (!act || !agent) return;
    host.onAction?.({ type: act.dataset.act as ShelfAction["type"], id: agent.id });
    if (act.dataset.act === "hide") host.onClose?.();
  });
  function renderTimes() {
    if (!agent) return;
    const t = Date.now();
    const n = agent.tasksDone;
    text(stats, n ? `${timeFor(agent, t)} · ${n === 1 ? "1 task" : `${n} tasks`} done today` : timeFor(agent, t));
    const since = detail?.thoughtAt ? t - detail.thoughtAt : null;
    text(thinkAgo, since === null ? "" : since < 5000 ? "just now" : `${formatSpan(since)} ago`);
    steps.querySelectorAll<HTMLTimeElement>("time").forEach((node) => {
      text(node, ago(t - Number(node.dataset.at)));
    });
  }

  function renderPlan(plan: PlanItem[]) {
    const key = JSON.stringify(plan);
    if (key === planKey) return;
    planKey = key;
    const done = plan.filter((p) => p.status === "done").length;
    text(count, `${done} of ${plan.length} done`);
    const win = planWindow(plan);
    planList.replaceChildren();
    if (win.before) planList.append(row("dm-n-fold", `${win.before} earlier ${win.before === 1 ? "step" : "steps"} done`));
    for (const p of win.items) {
      const li = document.createElement("li");
      li.dataset.status = p.status;
      if (p.status === "active") li.setAttribute("aria-current", "step");
      const label = p.status === "done" ? "Done: " : p.status === "active" ? "In progress: " : "To do: ";
      li.innerHTML = `<span class="dm-n-check" aria-hidden="true"></span><span><span class="dm-sr"></span><span class="dm-n-p-text"></span></span>`;
      li.querySelector(".dm-sr")!.textContent = label;
      li.querySelector(".dm-n-p-text")!.textContent = p.text;
      planList.append(li);
    }
    if (win.after) planList.append(row("dm-n-fold", `${win.after} more to do`));
  }

  function row(cls: string, value: string) {
    const li = document.createElement("li");
    li.className = cls;
    li.textContent = value;
    return li;
  }

  function renderSteps(list: DetailStep[], names: boolean) {
    const shown = list.slice(0, STEP_ROWS);
    const key = JSON.stringify([names, shown]);
    if (key === stepsKey) return;
    stepsKey = key;
    steps.replaceChildren();
    for (const s of shown) {
      const li = document.createElement("li");
      const main = names ? s.intent || s.text : s.plain;
      const sub = names && s.intent ? s.text : "";
      li.innerHTML = `<svg class="dm-n-glyph" viewBox="0 0 16 16" aria-hidden="true">${GLYPH[s.kind] ?? GLYPH.running}</svg><span class="dm-n-s"><span class="dm-n-s-main"></span>${sub ? `<span class="dm-n-s-sub"></span>` : ""}</span><time></time>`;
      li.querySelector(".dm-n-s-main")!.textContent = cap(main);
      if (sub) li.querySelector(".dm-n-s-sub")!.textContent = sub;
      const time = li.querySelector("time")!;
      time.dataset.at = String(s.at);
      time.dateTime = new Date(s.at).toISOString();
      li.dataset.kind = s.kind;
      steps.append(li);
    }
  }

  function render() {
    if (!agent) return;
    const a = agent;
    const d = detail;
    const names = opts.showFileNames;
    el.dataset.theme = opts.theme;
    el.dataset.phase = a.phase;
    portrait.dataset.phase = a.phase;
    portrait.dataset.kind = a.phase === "working" ? (a.kind ?? "thinking") : "";
    const nextStage = plantStage(a.tasksDone);
    if (nextStage !== stage) {
      plant.innerHTML = plantSvg(nextStage, stage);
      stage = nextStage;
    }

    text(tape, a.project);
    const sessionTitle = names && d?.title && d.title.toLowerCase() !== a.project.toLowerCase() ? d.title : "";
    text(title, sessionTitle);
    title.hidden = !sessionTitle;
    text(who, PROVIDER_NAME[a.provider]);
    const where = names && a.path ? a.path : "";
    text(path, where);
    path.hidden = !where;
    path.title = where;

    // The model's summary and the log's both name files; with names off the
    // plain status sentence stands in.
    const line = names && d?.summary ? d.summary : sentenceFor(a, names);
    text(summary, line);
    by.hidden = !(names && d?.summaryBy === "model");
    now.toggleAttribute("data-attention", a.phase === "needsYou");

    const hideText = !names;
    privateNote.hidden = !hideText || !d || !(d.task || d.thought || d.plan.length);

    ask.hidden = hideText || !d?.task;
    if (!ask.hidden && d?.task) {
      taskClamp.set(d.task);
      text(follow, d.followUp ? `Then: “${d.followUp}”` : "");
      follow.hidden = !d.followUp;
    }

    planS.hidden = hideText || !d?.plan.length;
    if (!planS.hidden && d) renderPlan(d.plan);

    think.hidden = hideText || !d?.thought;
    if (!think.hidden && d?.thought) {
      text(thinkLabel, d.thoughtKind === "reasoning" ? "Thinking" : "Last said");
      thoughtClamp.set(d.thought);
    }

    const list = d?.steps ?? [];
    recent.hidden = !list.length;
    if (list.length) renderSteps(list, names);

    if (open) open.hidden = !a.path;
    renderTimes();
  }

  const tick = window.setInterval(renderTimes, 1000);

  return {
    element: el,
    titleId: `${id}-title`,
    set(a, d, hat, o) {
      agent = a;
      detail = d;
      opts = o;
      hatStyle(portrait, hat);
      render();
    },
    destroy() {
      window.clearInterval(tick);
      el.remove();
    },
  };
}

/**
 * Text clamped to a few lines, with a "Show more" button that only appears
 * when the clamp hides something. New text closes it again.
 */
function clampable(node: HTMLElement, button: HTMLButtonElement) {
  let open = false;
  let current = "";
  const sync = () => {
    node.toggleAttribute("data-open", open);
    button.setAttribute("aria-expanded", String(open));
    button.textContent = open ? "Show less" : "Show more";
    if (!open) button.hidden = node.scrollHeight <= node.clientHeight + 1;
  };
  button.addEventListener("click", () => {
    open = !open;
    sync();
  });
  return {
    set(value: string) {
      if (value !== current) {
        current = value;
        node.textContent = value;
        open = false;
      }
      sync();
      // Measured again once it has laid out, for a section that was hidden.
      requestAnimationFrame(sync);
    },
  };
}

function cap(s: string): string {
  return s ? s.charAt(0).toUpperCase() + s.slice(1) : s;
}
