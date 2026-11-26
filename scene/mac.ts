import { createDemo, type Demo } from "./demo";
import { createShelf } from "./shelf";
import type { AgentView, ShelfOptions } from "./types";

type HostOptions = Partial<ShelfOptions> & { demo?: boolean };
type Outgoing =
  | { type: "ready" }
  | { type: "size"; width: number; height: number }
  | { type: "action"; action: "open" | "hide"; id: string };

declare global {
  interface Window {
    deskmates: {
      setAgents(list: AgentView[]): void;
      setOptions(options: HostOptions): void;
      clickAt(x: number, y: number): void;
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

const shelf = createShelf(stage, {
  host: "mac",
  label: "deskmates",
  onAction(action) {
    if (action.id.startsWith("demo-")) {
      if (action.type === "hide") demo?.remove(action.id);
      return;
    }
    post({ type: "action", action: action.type, id: action.id });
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
    const target = el?.closest<HTMLElement>("button:not([inert] *)");
    if (target) target.click();
    else shelf.closeCards();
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
