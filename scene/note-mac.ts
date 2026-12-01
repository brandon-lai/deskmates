import { createCard } from "./note";
import type { AgentDetail, AgentView, Theme } from "./types";

/**
 * The page in the Mac app's card panel. The native side pushes the agent, its
 * detail and the options; the page reports its height and the buttons pressed.
 */

type Outgoing =
  | { type: "ready" }
  | { type: "size"; height: number }
  | { type: "close" }
  | { type: "action"; action: "open" | "hide"; id: string };

interface Payload {
  agent: AgentView;
  detail: AgentDetail | null;
  hat: number;
  theme: Theme;
  showFileNames: boolean;
}

declare global {
  interface Window {
    deskmatesCard: {
      set(payload: Payload): void;
      /** Focus the card itself, so VoiceOver starts at the top and Tab finds the buttons. */
      focus(): void;
    };
  }
}

const native = (window as unknown as { webkit?: { messageHandlers?: { deskmatesCard?: { postMessage(m: Outgoing): void } } } }).webkit
  ?.messageHandlers?.deskmatesCard;
const post = (m: Outgoing) => native?.postMessage(m);

const card = createCard({
  host: "mac",
  onAction: (a) => post({ type: "action", action: a.type, id: a.id }),
  onClose: () => post({ type: "close" }),
});
card.element.dataset.host = "mac";
document.getElementById("stage")!.append(card.element);

window.deskmatesCard = {
  set(p) {
    document.documentElement.dataset.theme = p.theme;
    card.set(p.agent, p.detail, p.hat, { theme: p.theme, showFileNames: p.showFileNames });
  },
  focus() {
    card.element.focus({ preventScroll: true });
  },
};

document.addEventListener("keydown", (e) => {
  if (e.key === "Escape") {
    e.preventDefault();
    post({ type: "close" });
  }
});

// The height the card wants with nothing scrolled away. The panel may be
// shorter on a small screen, in which case the body scrolls.
const body = card.element.querySelector<HTMLElement>(".dm-n-body")!;
let last = 0;
let queued = false;
function measure() {
  queued = false;
  const h = Math.ceil(card.element.offsetHeight - body.clientHeight + body.scrollHeight);
  if (h === last) return;
  last = h;
  post({ type: "size", height: h });
}
const soon = () => {
  if (queued) return;
  queued = true;
  requestAnimationFrame(measure);
};
new ResizeObserver(soon).observe(card.element);
new MutationObserver(soon).observe(card.element, { subtree: true, childList: true, characterData: true, attributes: true });

post({ type: "ready" });
