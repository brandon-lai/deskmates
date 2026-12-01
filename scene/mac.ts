import { createDemo, type Demo } from "./demo";
import { createShelf } from "./shelf";
import type { AgentView, ShelfOptions } from "./types";

type HostOptions = Partial<ShelfOptions> & { demo?: boolean };
type Rect = { x: number; y: number; width: number; height: number };
type Outgoing =
  | { type: "ready" }
  | { type: "size"; width: number; height: number }
  | { type: "select"; id: string; rect: Rect; hat: number };

declare global {
  interface Window {
    deskmates: {
      setAgents(list: AgentView[]): void;
      setOptions(options: HostOptions): void;
      clickAt(x: number, y: number): void;
      /** Marks the robot whose card is open (null for none). */
      setSelected(id: string | null): void;
      /** A demo robot's view and detail, as JSON (the native side knows the real ones). */
      demoCard(id: string): string | null;
      /** Where a robot sits now, and its hat, for a card that follows it. */
      locate(id: string): { rect: Rect; hat: number } | null;
      /** "Hide" on a demo robot's card. */
      hideDemo(id: string): void;
    };
    webkit?: { messageHandlers?: { deskmates?: { postMessage(message: Outgoing): void } } };
  }
}

const native = window.webkit?.messageHandlers?.deskmates;
const post = (m: Outgoing) => native?.postMessage(m);

const stage = document.getElementById("stage")!;
let real: AgentView[] = [];
let demoAgents: AgentView[] = [];
let demo: Demo | null = null;

const rectOf = (r: DOMRect): Rect => ({ x: r.x, y: r.y, width: r.width, height: r.height });

const shelf = createShelf(stage, {
  host: "mac",
  label: "deskmates",
  onSelect(id, anchor) {
    post({ type: "select", id, rect: rectOf(anchor), hat: shelf.hatOf(id) });
  },
});

const push = () => shelf.setAgents([...real, ...demoAgents]);

function setDemo(on: boolean) {
  if (on && !demo) {
    demo = createDemo((list) => {
      demoAgents = list;
      push();
    });
    demo.start();
  } else if (!on && demo) {
    demo.stop();
    demo = null;
    demoAgents = [];
    push();
  }
}

window.deskmates = {
  setAgents(list) {
    real = list;
    push();
  },
  setOptions(options) {
    if (options.demo !== undefined) setDemo(options.demo);
    shelf.setOptions(options);
  },
  clickAt(x, y) {
    const el = document.elementFromPoint(x, y);
    el?.closest<HTMLElement>("button:not([inert] *)")?.click();
  },
  setSelected(id) {
    shelf.setSelected(id);
  },
  demoCard(id) {
    const agent = demoAgents.find((a) => a.id === id);
    const detail = demo?.detail(id);
    return agent && detail ? JSON.stringify({ agent, detail }) : null;
  },
  locate(id) {
    const recess = shelf.buttonFor(id)?.querySelector(".dm-recess");
    return recess ? { rect: rectOf(recess.getBoundingClientRect()), hat: shelf.hatOf(id) } : null;
  },
  hideDemo(id) {
    demo?.remove(id);
  },
};

let last = "";
new ResizeObserver(() => {
  const r = stage.getBoundingClientRect();
  const size = { width: Math.ceil(r.width), height: Math.ceil(r.height) };
  const key = `${size.width}x${size.height}`;
  if (key === last) return;
  last = key;
  post({ type: "size", ...size });
}).observe(stage);

// Opened in a browser for development: play the demo, and take ?theme=night.
if (!native) {
  const q = new URLSearchParams(location.search);
  window.deskmates.setOptions({ demo: q.get("demo") !== "0", theme: q.get("theme") === "night" ? "night" : "day" });
}

post({ type: "ready" });
