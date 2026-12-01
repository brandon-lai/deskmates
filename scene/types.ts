export type Provider = "claude" | "codex" | "copilot";

/** What the agent is doing, from the shelf's point of view. */
export type Phase = "working" | "needsYou" | "done" | "idle" | "asleep";

/** While working: which kind of work, so the robot and monitor can act it out. */
export type Kind = "typing" | "reading" | "running" | "thinking" | "delegating";

export interface AgentView {
  id: string;
  provider: Provider;
  /** Display name, usually the project folder. */
  project: string;
  /** Working directory, home-relative where possible. */
  path?: string;
  phase: Phase;
  kind?: Kind;
  /**
   * While working: a verb-first status line, e.g. "editing renderer.ts".
   * While needsYou with a permission: what it wants to do, e.g. "run git push".
   */
  activity?: string;
  /** The same text without file names or commands, for screenshots. */
  activityPlain?: string;
  /** Why the agent is blocked, when phase is needsYou. */
  reason?: "permission" | "question";
  /** Epoch ms when the current phase began. */
  phaseSince: number;
  /** Epoch ms when the current turn began, while working or blocked. */
  workingSince?: number;
  tasksDone: number;
  /** Stable hat colour index (0-5) chosen by the host. */
  hat?: number;
}

export type Theme = "day" | "night";

export interface ShelfOptions {
  theme: Theme;
  showFileNames: boolean;
  paused: boolean;
  maxCubbies: number;
  /** The line under the "Empty desk" tape when there are no agents. */
  emptyCaption: string;
}

export type ShelfAction = { type: "open" | "hide"; id: string };

export type PlanStatus = "pending" | "active" | "done";

export interface PlanItem {
  id: string;
  text: string;
  status: PlanStatus;
}

export interface DetailStep {
  /** The caption, e.g. "editing cart.tsx". */
  text: string;
  plain: string;
  /** Why the agent made the call, in its own words, when it says. */
  intent?: string;
  kind: Kind;
  /** Epoch ms. */
  at: number;
}

/** What the card shows beyond the robot's state (mac/Sources/DeskmatesCore/Model.swift). */
export interface AgentDetail {
  id: string;
  /** A name for the session, when the agent keeps one. */
  title?: string;
  /** The person's latest request that reads as a task. */
  task?: string;
  taskAt?: number;
  /** A shorter message sent after it, such as "continue". */
  followUp?: string;
  plan: PlanItem[];
  /** The latest reasoning, or failing that the latest thing it wrote. */
  thought?: string;
  thoughtAt?: number;
  thoughtKind?: "reasoning" | "said";
  intent?: string;
  recap?: string;
  /** Newest first. */
  steps: DetailStep[];
  /** One or two sentences on what it's doing now. */
  summary?: string;
  /** "model" when an on-device model wrote the summary. */
  summaryBy?: "model" | "log";
}

export const PROVIDER_NAME: Record<Provider, string> = {
  claude: "Claude Code",
  codex: "Codex",
  copilot: "Copilot CLI",
};

export const HATS = ["yellow", "green", "blue", "red", "violet", "orange"] as const;
