# deskmates

deskmates reads the session logs your coding agents already write and puts each live
session on a tiny shelf on your Mac desktop, as a robot at its own desk acting out what
the agent is doing right now.

![Five little robots at their desks on a birch shelf under a blue sky. The one in the middle is standing up and waving because its agent has a question.](app/opengraph-image.png)

- **Website:** https://deskmates-mac.vercel.app (the hero is the real shelf, running a
  scripted session)
- **Download:** [Deskmates.dmg](https://github.com/brandon-lai/deskmates/releases/latest/download/Deskmates.dmg),
  macOS 14 or later, Apple silicon and Intel

It works with Claude Code, Codex and Copilot CLI. When an agent stops for your
permission or asks a question, its robot stands up, looks out of the screen and waves,
so you can tell who's stuck from across the room. Every finished task grows the plant on
its desk.

## Install

1. Open `Deskmates.dmg` and drag Deskmates to Applications.
2. Open it. deskmates isn't notarized (see [Decisions](#decisions)), so macOS blocks
   the first launch. Open **System Settings › Privacy & Security**, scroll to the
   message about Deskmates and click **Open Anyway**. Or run this once in Terminal:

   ```sh
   xattr -dr com.apple.quarantine /Applications/Deskmates.app
   ```

3. Start Claude Code, Codex or Copilot CLI in any terminal. A robot sits down within a
   couple of seconds.

On macOS 15 and later, right-click › Open no longer bypasses Gatekeeper for an app that
isn't notarized, which is why the steps above use Open Anyway.

## Using it

- **The shelf** sits on the desktop, under your windows. Drag it anywhere by the wood or
  a cubby. It pauses its animation while windows cover it completely.
- **Click a robot** to open its card, beside its cubby:
  - **Now**: one or two sentences on what it's doing and why. On macOS 26 with Apple
    Intelligence on, Apple's on-device model writes this while the agent works.
    Otherwise it's assembled from the log: the plan step it's on, or the reason it
    gave for its last tool call.
  - **You asked**: your latest request, plus anything short you sent after it, such as
    "continue".
  - **Plan**: its to-do list, with the step it's on. Claude Code's todos and tasks,
    Codex's `update_plan` and Copilot CLI's todo table all show here.
  - **Thinking**: its latest reasoning, where the log keeps it readable. Otherwise
    **Last said**, the last thing it wrote to you.
  - **Recent steps**: its last few tool calls, each with the reason it gave, where it
    gave one.
  - **Open folder** and **Hide from shelf**.

  Escape, a click elsewhere or another click on the robot closes it, and focus goes
  back to where you were. With **Show File Names** off, the card shows only the
  status, so a screenshot doesn't show your request or its thinking.
- **The menu bar robot** gets a red dot when an agent needs you. Its menu (also on a
  right-click on the shelf) gives a summary such as "1 needs you · 2 working", one item
  per agent that opens its card (hold Option to open its folder instead), and: Show Shelf, Size, Theme (Match System, Day or
  Night), Keep Shelf Above Windows, Show File Names,
  Show Demo Robots, Show N Hidden Robots, Reset Shelf Position, Open at Login, About and
  Quit. This menu is also the keyboard path to everything on the shelf.
- **More agents than fit** collapse into a "+N" tile at the end of the shelf. The shelf
  holds as many cubbies as the screen is wide, up to ten, and a robot that needs you
  always gets one.

What each pose means is in [DESIGN.md](DESIGN.md#states-the-robots-acting).

## How it works

deskmates is a menu bar app (Swift, AppKit) with the shelf drawn in a transparent
`WKWebView`. The scene is the same vanilla TypeScript SVG code the website runs, so the
site's demo is the real thing.

Every two seconds it looks for live sessions, and every half second it reads the new
lines in each one's log:

| Agent | Reads | How "needs you" is known |
| --- | --- | --- |
| Claude Code | `~/.claude/projects/<project>/<session>.jsonl` for activity, `~/.claude/sessions/<pid>.json` for status | The status file says it's waiting on a permission prompt or a question. Older versions without that file use the Codex rule below. |
| Codex | `~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl` | Questions are logged. Approval prompts are not, so a pending file tool with 7 seconds of silence, or a command that never started a process, counts as waiting on you. Off when the approval policy is `never`. |
| Copilot CLI | `~/.copilot/session-state/<session>/events.jsonl` | `permission.requested` and `ask_user` are logged. Requests Copilot approves on its own within 0.75 s never flash. |

It also checks which agent processes are running, so a closed terminal clears its desk.
A session goes to sleep after 10 minutes idle and leaves the shelf after 3 hours.

The card reads the same logs. It starts from the last megabyte, like the shelf does. The first time you open a card, it reads back up to 48 MB further for
your request and the plan, matching only the lines that could hold them.

| Agent | Your request | Plan | Thinking |
| --- | --- | --- | --- |
| Claude Code | `user` messages, without compaction summaries | `TodoWrite`, `TaskCreate` and `TaskUpdate` | `thinking` blocks when readable (newer models keep only a signature), else its last text |
| Codex | `UserMessage` items | `update_plan` | reasoning summaries when present, else its last message |
| Copilot CLI | `user.message` you typed (not agent notices) | `INSERT`, `UPDATE` and `DELETE` on its `todos` table, and `report_intent` | `reasoningText`, and each tool call's `intentionSummary` |

### Privacy

deskmates only reads. It adds no hooks, changes no agent settings, writes nothing into
those folders and makes no network requests. Its fonts and scene ship inside the app.
The only thing it stores is its own preferences: the menu's settings and where you put
the shelf.

The card's summary is written by Apple's on-device model, the Foundation Models
framework, which runs on the Mac and sends nothing anywhere. Nothing from a card is
kept after you quit.

## Build from source

You need Node 20 or later and Xcode 16 or later (Swift 6).

```sh
git clone https://github.com/brandon-lai/deskmates
cd deskmates && npm install
mac/scripts/bundle.sh                 # universal app and DMG in mac/dist
ARCH=native mac/scripts/bundle.sh     # this Mac's architecture only, faster
swift test --package-path mac         # parser and tracker tests
npm run dev                           # the website on localhost:3000
```

| Path | What it is |
| --- | --- |
| `scene/` | The shelf, cubbies, robots and demo script (TypeScript, no dependencies). `npm run scene` bundles it into `mac/Scene`. |
| `mac/Sources/DeskmatesCore` | Log discovery, the three parsers and the state tracker. No UI. |
| `mac/Sources/Deskmates` | The app: shelf panel, menu bar, preferences. |
| `app/`, `components/` | The website (Next.js, shadcn/ui on Base UI, Tailwind v4). |
| `brand/icon.svg` | The app icon. The site's icons are cut from it. |

## Decisions

The brief was a pixel-agents-style tracker that lives on the desktop: cute
workstations instead of an office, using the robots from brandon-lai.github.io, cute
enough to share. These are the calls that brief left open.

- **Name: deskmates.** The robots are the colleagues at the next desks. It's short, it
  says what you see, and "your deskmates" reads naturally in a tweet.
- **A shelf of cubbies, not a room.** pixel-agents is a top-down office you open. A
  desktop corner needs something you read at a glance, side by side, without opening
  anything. A collectible figurine shelf does that, and each cubby is a dollhouse
  cutaway of one desk. The reasoning is in [DESIGN.md](DESIGN.md).
- **Logs, not hooks.** Hooks would mean editing each agent's settings and would break
  when they change. Reading the logs works with every session already running, needs
  no setup and can't interfere with an agent. The cost is the Codex approval guess
  above.
- **On the desktop, under windows.** It's ambient, like a desk ornament. Keep Shelf
  Above Windows exists for people who want it visible all the time.
- **A card, not a modal sheet.** The card opens beside the robot as its own small
  window. It takes keyboard focus while it's open, then hands it back to the app you
  were in. The shelf itself never takes focus, so a click on a robot can't quietly eat
  the keystrokes meant for your terminal.
- **On-device summaries, only while working.** A small model is good at saying what
  the agent is doing from its plan and reasoning. When it's waiting for you, finished
  or resting, the log already says so exactly, and the model tends to make up a reason.
  So those lines always come from the log. Every model line is checked before it's
  shown. One that claims the agent needs you when it doesn't is dropped, and so is one
  that reads the prompt back or repeats its reason.
- **Hidden robots are for this session.** Hide is "not now", not "never": the hidden
  list is kept in memory and clears when you quit. Show N Hidden Robots brings them
  back sooner.
- **Not notarized.** Notarizing needs a paid Apple Developer ID. The app is signed ad
  hoc, so the first launch needs Open Anyway. See below.
- **Light-only website.** The page is the sunny daytime desktop the shelf sits on. Its
  dark state is the hero's **Lights off** switch, which shows the walnut night shelf on
  purpose rather than following the system setting.
- **Website at deskmates-mac.vercel.app.** `deskmates.vercel.app` belongs to someone
  else.

### Notarizing a release

With an Apple Developer Program membership ($99 a year):

```sh
codesign --force --deep --options runtime --timestamp \
  --sign "Developer ID Application: <Your Name> (<TEAMID>)" mac/dist/Deskmates.app
# rebuild the DMG from the signed app, then:
xcrun notarytool submit mac/dist/Deskmates.dmg --keychain-profile <profile> --wait
xcrun stapler staple mac/dist/Deskmates.dmg
```

## Design

The direction, tokens and the reasoning behind them are in [DESIGN.md](DESIGN.md): a
collectible figurine shelf in daylight, full palette with six hat colours, and one
signature, the robot that stands up and waves when its agent needs you.

## License

MIT. The robots were first drawn for [brandon-lai.github.io](https://brandon-lai.github.io).
