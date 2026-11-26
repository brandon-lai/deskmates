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

export const PROVIDER_NAME: Record<Provider, string> = {
  claude: "Claude Code",
  codex: "Codex",
  copilot: "Copilot CLI",
};

export const HATS = ["yellow", "green", "blue", "red", "violet", "orange"] as const;
