---
name: deskmates
version: 1.0.0
summary: A tiny shelf on the Mac desktop where every coding agent (Claude Code, Codex, Copilot CLI) is a robot at its own desk, acting out what the agent is doing right now.
colors:
  background: "oklch(0.975 0.007 235)"
  surface: "oklch(0.945 0.012 235)"
  foreground: "oklch(0.215 0.022 262)"
  mutedForeground: "oklch(0.450 0.022 258)"
  border: "oklch(0.860 0.014 240)"
  primary: "oklch(0.585 0.205 25)"
  primaryForeground: "oklch(0.985 0.006 25)"
  ring: "oklch(0.585 0.205 25)"
  sky: "oklch(0.800 0.075 232)"
  skyDeep: "oklch(0.700 0.090 236)"
  birch: "oklch(0.875 0.045 78)"
  birchEdge: "oklch(0.780 0.060 68)"
  birchShade: "oklch(0.700 0.065 62)"
  tape: "oklch(0.255 0.024 262)"
  tapeInk: "oklch(0.955 0.010 90)"
  attention: "oklch(0.830 0.165 82)"
  success: "oklch(0.652 0.140 160)"
  leaf: "oklch(0.600 0.150 145)"
  hatYellow: "oklch(0.807 0.166 81.8)"
  hatGreen: "oklch(0.652 0.140 159.8)"
  hatBlue: "oklch(0.623 0.188 259.8)"
  hatRed: "oklch(0.673 0.214 24.5)"
  hatViolet: "oklch(0.606 0.219 292.7)"
  hatOrange: "oklch(0.727 0.176 41.2)"
  robotFace: "oklch(0.990 0.004 90)"
  robotInk: "oklch(0.188 0.006 285.8)"
  nightBackground: "oklch(0.190 0.025 262)"
  walnut: "oklch(0.430 0.055 55)"
typography:
  display:
    fontFamily: "Bricolage Grotesque, system-ui, sans-serif"
    fontSize: "76px"
    fontWeight: 800
    lineHeight: 1.0
    letterSpacing: "-0.035em"
  heading:
    fontFamily: "Bricolage Grotesque, system-ui, sans-serif"
    fontSize: "40px"
    fontWeight: 800
    lineHeight: 1.08
    letterSpacing: "-0.025em"
  subheading:
    fontFamily: "Bricolage Grotesque, system-ui, sans-serif"
    fontSize: "25px"
    fontWeight: 700
    lineHeight: 1.2
  body:
    fontFamily: "Figtree, system-ui, sans-serif"
    fontSize: "18px"
    fontWeight: 400
    lineHeight: 1.55
  control:
    fontFamily: "Figtree, system-ui, sans-serif"
    fontSize: "16px"
    fontWeight: 700
    lineHeight: 1.25
  tape:
    fontFamily: "Bricolage Grotesque, system-ui, sans-serif"
    fontSize: "11px"
    fontWeight: 700
    lineHeight: 1.0
    letterSpacing: "0.08em"
    fontVariation: "'wdth' 75"
  caption:
    fontFamily: "Figtree, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 400
    lineHeight: 1.3
spacing:
  xxs: "2px"
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  xxl: "40px"
  section: "96px"
rounded:
  cubby: "10px"
  shelf: "18px"
  control: "14px"
  card: "20px"
  stage: "28px"
  pill: "9999px"
---

# deskmates design

## The product in one sentence

deskmates reads the session logs your coding agents already write and puts each live
session on a tiny shelf on your desktop as a robot at its own desk. The robot acts out
the session: typing, reading, running a command, thinking, waiting on you, finished or
asleep.

## Scene

A developer has two or three agents running in terminals they've stopped watching. A
corner of the screen they glance at between other work tells them who's busy, who's
stuck and who's done. The light is whatever the room is: the shelf follows the Mac's
appearance, with the birch daytime shelf at day and walnut with desk lamps at night. The
landing page is a sunny daytime page. Its job is to make someone want this sitting on
their own desktop, and to screenshot well on Twitter.

## Modes

- **The shelf (Mac app and the live demo): Experience.** The robots are the interface.
  The chrome is a shelf, Dymo tape labels and the card a robot opens.
- **The landing page: Persuade.** One idea per screen. The download is visible on the
  first screen, and the hero *is* the product running live.

## World: a collectible figurine shelf

The category's rut is a dark dashboard with neon status pills, or (pixel-agents' answer)
a top-down pixel-art office. From the audience's own world:

1. Blind-box figurines in acrylic display cubbies (Pop Mart, Sonny Angel). Plastic.
2. Dymo embossed label tape on a shelf edge. Plastic tape and raised letters.
3. A birch plywood wall shelf from a flat-pack store. Wood.
4. Dollhouse rooms cut away to show the inside (Sylvanian Families). Wood, paper, felt.
5. A desk plant that grows while you're not looking. Living thing, terracotta.
6. A desk lamp left on in an office at night. Metal, light.

The figurine shelf carries the mechanism best. Each agent is a collectible in its own
little room. You see all of them at once, side by side, and none of them needs opening.
From the other entries the shelf borrows Dymo tape for names, the dollhouse cutaway for
each cubby, the plant as the record of finished work and the lamp as "someone's
working".

Mirror test: a neighbouring "AI agent monitor" would land on dark, neon and monospace, or
on pixel art. This build is daylit vector toys on birch, with no monospace except in
the shell commands you copy into Terminal.

## Colour posture: full palette, four roles

- **Sky** (`sky`): the desktop wallpaper behind the shelf on the landing page. It's the
  only large colour field.
- **Birch** (`birch`, `birchEdge`, `birchShade`): the shelf itself. It's warm wood
  against cool sky, so the object reads on any wallpaper.
- **Hats**: the six hat colours from the original robots, one per agent. A hat colour
  also tints that cubby's wallpaper at 14%. Colours are assigned in order of arrival, so
  two agents never share one while there are six or fewer.
- **Leaf** (`leaf`): the plant's green, and the fill of the one slider, which grows
  it. It sits at hue 145, apart from `success` (160), so a plant never reads as a
  "done" signal.
- **Tomato** (`primary`): the one action colour on the page (Download) and the focus
  ring. It is the red hat's hue, darkened to 0.585 L so text on it passes 4.5:1.

State colours are fixed and never decorative. `attention` (yellow) is only for "needs
you" and `success` (green) only for "done". Neutrals are tinted toward the sky hue (235),
and no surface is pure white or black. The robot's face uses `robotFace`, a warm
near-white.

## Type

- **Bricolage Grotesque** (display, headings and Dymo tape). It's chunky and a little
  toy-like at 800. At `wdth` 75 and weight 700, uppercase, it reads like embossed label
  tape, a single face that covers both the toy-box headline and the label. The tape's
  uppercase and tracking are the physical label's lettering, not an eyebrow above a
  heading.
- **Figtree** (body, controls and the activity line). It's a friendly geometric with
  open counters that stays legible at the 12px scene caption.
- The hero headline uses `clamp(2.75rem, 7vw, 4.75rem)`. The front matter records the
  maximum.
- Three weights only: 400, 700, 800.

## Atoms

- **Radius**, concentric: shelf 18, cubby 10 (an 8px wood frame between them), stage
  28 around the hero wallpaper, controls 14 (chunky like a toy button, not pills).
- **Shadow**: the shelf floats on the wallpaper with two layers,
  `0 18px 40px oklch(0.25 0.05 240 / .28), 0 4px 10px oklch(0.25 0.05 240 / .18)`.
  Page controls use the quiet single shadow. Lamp light at night is a soft cone polygon
  (a physical light source tied to the working state), not a glow halo.
- **Easing**: `--ease-out: cubic-bezier(0.23, 1, 0.32, 1)` for UI,
  `--ease-settle: cubic-bezier(.22, 1, .36, 1)` for settling motion. Character
  animation (hops, waves) may overshoot because the robots are toys, not UI state. Page
  controls never overshoot.
- **Durations**: press 140ms, hover 120ms, card in 300ms (out 150ms), bubble pop 260ms.
  On the site the card enters with opacity, 4px of blur and 12px of rise, and leaves
  with the reverse at -12px. Under reduced motion both are a 150ms fade. The Mac panel
  fades in 150ms and out 120ms.

## Components

- **Shelf**: a birch frame with rounded corners, a row of cubbies and a thick base plank.
  In the Mac app you drag the shelf anywhere, wood or cubby alike. A short click opens
  that robot's card.
- **Cubby**: a dollhouse cutaway, 150 × 132 units, with a striped wallpaper in the hat
  tint, a floor, a desk, a monitor, a lamp, a mug, a plant and the robot. Under it, a Dymo
  tape with the project name and a caption with the current activity.
- **Robot**: the robot from the original site, unchanged in proportion: a white rounded
  square face, dot eyes, pink cheek dashes, a bucket hat and overalls with straps and a
  pocket in the hat colour, and stick limbs. The only additions are poses and closed eyes.
- **Monitor**: shows what the agent is doing in one glyph. Typing shows code lines
  writing themselves, reading shows a page scrolling, running shows a prompt with a
  blinking block, needs-you shows `?` on yellow and done shows a check on green. When the
  agent is asleep the monitor is off.
- **Plant**: grows a stage for every finished task: sprout, 1, 3, 6, then a flower in
  the hat colour at 10.
- **The card**: click a robot and its card opens. On the Mac it's a 400pt panel just
  above the cubby. On the site it's a dialog. The two share `scene/note.ts` and one
  stylesheet.
  - The head is a portrait of the robot's own cubby in a birch frame, live and acting
    out the same state. Beside it are the project on Dymo tape, the session's title,
    the agent and path, and how long it has been working.
  - The body is the card colour (`--dm-card`, warm paper) in sections divided by
    hairlines: **Now** (15px, the summary), **You asked** (the request on a tinted
    well), **Plan** (checks: green filled when done, a dot for the current step, an
    empty ring for to-do), **Thinking** or **Last said**, and **Recent steps** (one
    glyph per kind of work, matching the monitor). Requests and thoughts clamp at 4
    lines behind **Show more**.
  - When it needs you, **Now** takes a 4px `attention` bar and bold text.
  - Corners are 28px, the stage radius. Actions are 40px tall with 14px corners, the
    page's control radius.
  - At night the card turns slate, and its Dymo tape turns white so the name stays
    readable.
  - The selected robot's cubby wears a 2px ring in its hat colour, offset by 2px of
    birch.
- **Empty shelf**: one empty desk, monitor off, tape `EMPTY DESK`, and the caption
  "Start Claude Code, Codex or Copilot CLI".

## States (the robot's acting)

| Agent state | Robot | Monitor | Lamp |
| --- | --- | --- | --- |
| typing (edit, write, patch) | hands on keyboard, tapping; eyes on the monitor | code lines writing | on |
| reading (read, search, fetch) | leans toward the monitor; eyes on it | page scrolling | on |
| running (shell) | hands rest; eyes on the monitor | prompt and blinking block | on |
| thinking | eyes up; thought bubble | dim dots | on |
| delegating (sub-agent) | as thinking; a mini robot hops beside the desk | two tiny heads | on |
| needs you (permission, question) | **stands, turns its eyes to you, waves; `!` bubble** | `?` on yellow | on |
| done (in the last 45s) | arms up, two hops; check bubble; the plant grows | check on green | on |
| idle | sits back, eyes forward, legs swinging; steam off the mug | screensaver dot | off |
| asleep (10 min idle) | slumps, head tipped, eyes closed, `z`s | off, LED amber | off |

## Signature

**They look up at you.** Every other state keeps the robot's eyes on its monitor. When an
agent needs you, its robot stands up from the desk, looks straight out of the screen and
waves. It's the one motion that breaks the shelf's rhythm, so it's what you notice from
across the room. The second charm is the plant, which grows a leaf every time an agent
finishes a task.

## Card copy

**Now** is a status, not a chat reply. It's one or two sentences in the present
tense, says "it" for the agent and "you" for the person, and gives the reason when
there is one: "It's reading checkout.ts to find where tax is added, so the discount can
come off first." The section headings are plain nouns, with no colons.

## Motion rules

- Every loop is tied to a state. Nothing moves for decoration. Idle robots blink and swing
  their legs, and that is all.
- `prefers-reduced-motion: reduce` stops all loops and shows each state as a still pose.
  The bubbles, the monitor glyph and the caption still say the state, so motion is never
  the only channel.
- The Mac app pauses every animation while the shelf is fully covered by other windows.
- The landing page's one authored moment is the hero shelf playing a scripted session.
  Its other sections are still until you choose a state.

## Copy

The voice is plain and a little warm. The robots are "deskmates" and agents are agents.
No exclamation marks. Captions are verb-first and lower case, like a status line
("editing renderer.ts", "needs your OK").

## Lint notes

- sloplint gate 20 (Hallmark stamp) is hallmark's own bookkeeping and doesn't apply.
- The Dymo tape's uppercase and tracking are object lettering on a physical label
  (gate 67 waiver).
- Monospace appears in one place: the copyable commands in the install section
  (`.command`). They are text you paste into Terminal, so they're set the way Terminal
  will show them. Paths elsewhere are Dymo tape in Bricolage.
- The landing page is light-only on purpose (see Scene). Its dark state is the hero's
  Lights off switch, which shows the night shelf, not a page theme.
- Fonts are self-hosted through Fontsource packages, so the page makes no third-party
  font request.
- The clouds show from 64rem up. Below that they'd sit behind the headline.
- transitions-agent (83/100) flags the robots' keyframe loops for literal durations.
  Each loop is one beat of a character's acting (a 5.2s blink, a 2.8s curl of steam,
  a 480ms wave), so they stay literal. Every UI transition, on the page and on the
  cubby card, uses the duration and easing tokens above.
