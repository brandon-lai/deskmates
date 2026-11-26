/**
 * One cubby: a dollhouse cutaway, 150 x 132 units, with the floor at y 112.
 *
 * The robot is the one from brandon-lai.github.io, unchanged in proportion
 * (local origin between the soles, up is -y). It is split into two layers so the
 * desk can sit between them: legs, torso and head go behind the desk, arms go in
 * front of the keyboard. Both layers carry `.dm-body`, so a hop or a stand moves
 * them together.
 */

let clipSeq = 0;

const BOT_AT = "translate(66 96.5) scale(1.3)";

const botBack = () => `
<g class="dm-body">
  <g class="dm-leg dm-leg-l"><path class="dm-limb" d="M-4 -16V-3"/><rect class="dm-foot" x="-8.5" y="-3.2" width="7" height="3.2" rx="1.6"/></g>
  <g class="dm-leg dm-leg-r"><path class="dm-limb" d="M4 -16V-3"/><rect class="dm-foot" x="1.5" y="-3.2" width="7" height="3.2" rx="1.6"/></g>
  <rect class="dm-torso" x="-7.5" y="-31" width="15" height="17" rx="4.5"/>
  <path class="dm-strap" d="M-4 -31v7M4 -31v7"/>
  <rect class="dm-pocket" x="-3" y="-24" width="6" height="4" rx="1.2"/>
  <g class="dm-head">
    <rect class="dm-face" x="-11.5" y="-50" width="23" height="19.5" rx="5.5"/>
    <g class="dm-gaze"><g class="dm-eyes"><circle cx="-4.2" cy="-40" r="1.8"/><circle cx="4.2" cy="-40" r="1.8"/></g></g>
    <path class="dm-eyes-shut" d="M-6 -39.6q1.8 1.3 3.6 0M2.4 -39.6q1.8 1.3 3.6 0"/>
    <path class="dm-eyes-happy" d="M-6 -39.2q1.8 -2.6 3.6 0M2.4 -39.2q1.8 -2.6 3.6 0"/>
    <path class="dm-cheek" d="M-8.6 -36.4h2.4M6.2 -36.4h2.4"/>
    <path class="dm-hat" d="M-11 -48.6C-11 -57.8 11 -57.8 11 -48.6Z"/>
    <rect class="dm-hat" x="-14" y="-50.2" width="28" height="2.8" rx="1.4"/>
  </g>
</g>`;

const botArms = `
<g class="dm-body">
  <g class="dm-arm dm-arm-l"><path class="dm-limb" d="M-7 -27V-16"/><circle class="dm-hand" cx="-7" cy="-15" r="2.3"/></g>
  <g class="dm-arm dm-arm-r"><path class="dm-limb" d="M7 -27V-16"/><circle class="dm-hand" cx="7" cy="-15" r="2.3"/></g>
</g>`;

/** The whole robot in one group, for the mini helper and the landing page. */
export const robotSvg = `<g class="dm-bot">${botBack()}${botArms}</g>`;

const stripes = Array.from({ length: 11 }, (_, i) => `<rect x="${3 + i * 14}" y="0" width="6" height="109"/>`).join("");

export function roomSvg(): string {
  const n = ++clipSeq;
  const clip = `dm-screen-${n}`;
  return `<svg class="dm-room" viewBox="0 0 150 132" aria-hidden="true" focusable="false">
<defs><clipPath id="${clip}"><rect x="91.5" y="50.5" width="33" height="20" rx="1.2"/></clipPath><filter id="dm-soft-${n}" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="2.2"/></filter></defs>
<rect class="dm-wall" width="150" height="112"/>
<g class="dm-stripes">${stripes}</g>
<rect class="dm-skirting" x="0" y="108.5" width="150" height="3.5"/>
<rect class="dm-floor" x="0" y="112" width="150" height="20"/>
<path class="dm-boards" d="M0 118.5h150M0 125.5h150M38 112v6.5M96 118.5v7M60 125.5v6.5M128 112v6.5"/>

<g class="dm-window">
  <rect class="dm-frame" x="9" y="13" width="28" height="28" rx="2.5"/>
  <rect class="dm-glass" x="11.5" y="15.5" width="23" height="23" rx="1"/>
  <path class="dm-cloud" d="M14.5 25.5a2.4 2.4 0 0 1 2.6-3.1a3.2 3.2 0 0 1 6 .5a2.3 2.3 0 0 1 1.4 2.6z"/>
  <g class="dm-night-sky"><circle class="dm-moon" cx="28" cy="21.5" r="3.2"/><circle class="dm-moon-bite" cx="29.6" cy="20.4" r="2.6"/><path class="dm-star" d="M16 20.5h.01M19.5 32h.01M30.5 33.5h.01M14.5 35h.01"/></g>
  <path class="dm-mullion" d="M23 15.5v23M11.5 27h23"/>
</g>

<g class="dm-plant"></g>

<g class="dm-stool"><rect x="65" y="86" width="2" height="24"/><ellipse cx="66" cy="110.4" rx="7" ry="1.6"/></g>

<g class="dm-lamp">
  <path class="dm-cone" filter="url(#dm-soft-${n})" d="M37.5 58L47 56.5L64 78H24Z"/>
  <path class="dm-lamp-arm" d="M33 75.6L30.4 61.5L40.5 54.2"/>
  <circle class="dm-lamp-joint" cx="30.4" cy="61.5" r="1.3"/>
  <path class="dm-shade" d="M35.6 51.2L43 49.4L47.6 56.6L37 58.6Z"/>
  <ellipse class="dm-bulb" cx="42.3" cy="57.7" rx="3.4" ry="1.1" transform="rotate(-11 42.3 57.7)"/>
  <rect class="dm-lamp-base" x="27" y="75.4" width="12" height="2.4" rx="1.2"/>
</g>

<g class="dm-mug">
  <path class="dm-steam" d="M44.2 69q-1.2-2 0-4t0-4M47.2 69q-1.2-2 0-4t0-4"/>
  <path class="dm-mug-handle" d="M42.2 72.6h-1.4a1.8 1.8 0 0 0 0 3.6h1.4"/>
  <rect class="dm-mug-body" x="42" y="70.6" width="7.6" height="7.2" rx="1.4"/>
  <path class="dm-mug-band" d="M42 73.4h7.6"/>
</g>

<g class="dm-monitor">
  <rect class="dm-neck" x="106" y="72" width="4" height="5.8"/>
  <rect class="dm-foot-plate" x="101" y="76.6" width="14" height="1.6" rx=".8"/>
  <rect class="dm-bezel" x="89" y="48" width="38" height="25" rx="2.6"/>
  <rect class="dm-screen" x="91.5" y="50.5" width="33" height="20" rx="1.2"/>
  <g clip-path="url(#${clip})">
    <g class="dm-g dm-g-typing">
      <path class="dm-code dm-c1" pathLength="1" d="M95 54.5h13"/>
      <path class="dm-code dm-c2" pathLength="1" d="M99 58.5h17"/>
      <path class="dm-code dm-c3" pathLength="1" d="M99 62.5h10"/>
      <path class="dm-code dm-c4" pathLength="1" d="M95 66.5h15"/>
    </g>
    <g class="dm-g dm-g-reading">
      <g class="dm-scroll"><path class="dm-text" d="M95 54h26M95 58h21M95 62h24M95 66h16M95 70h26M95 74h21M95 78h24M95 82h16"/></g>
      <rect class="dm-highlight" x="94" y="60.4" width="29" height="3.2" rx="1"/>
    </g>
    <g class="dm-g dm-g-running">
      <g class="dm-scroll dm-scroll-fast"><path class="dm-out" d="M95 55h20M95 59h12M95 63h22M95 67h15M95 71h20M95 75h12M95 79h22M95 83h15"/></g>
      <rect class="dm-screen-mask" x="91.5" y="62.6" width="33" height="8"/>
      <path class="dm-prompt" d="M94.6 64.8l2.4 1.9-2.4 1.9"/>
      <rect class="dm-block" x="99" y="64.9" width="2.6" height="3.6" rx=".4"/>
    </g>
    <g class="dm-g dm-g-thinking"><circle cx="102" cy="60.5" r="1.7"/><circle cx="108" cy="60.5" r="1.7"/><circle cx="114" cy="60.5" r="1.7"/></g>
    <g class="dm-g dm-g-delegating">
      <rect class="dm-mini-face" x="96" y="55.5" width="9" height="8" rx="2.2"/><path class="dm-mini-eyes" d="M98.6 59.4h.01M102.4 59.4h.01"/>
      <rect class="dm-mini-face dm-mini-2" x="111" y="55.5" width="9" height="8" rx="2.2"/><path class="dm-mini-eyes" d="M113.6 59.4h.01M117.4 59.4h.01"/>
      <path class="dm-link" d="M106.4 59.5h3.2"/>
    </g>
    <g class="dm-g dm-g-needs"><rect class="dm-fill-attention" x="91.5" y="50.5" width="33" height="20"/><path class="dm-qmark" d="M104.6 56.6a3.4 3.4 0 1 1 4.6 3.2c-1 .4-1.2 1-1.2 2.2M108 65.6h.01"/></g>
    <g class="dm-g dm-g-done"><rect class="dm-fill-success" x="91.5" y="50.5" width="33" height="20"/><path class="dm-tick" d="M102 60.8l4 4 8-8"/></g>
    <g class="dm-g dm-g-idle"><circle class="dm-saver" cx="100" cy="56" r="1.5"/></g>
  </g>
  <circle class="dm-led" cx="108" cy="71.7" r=".7"/>
</g>

<g class="dm-bot dm-me" transform="${BOT_AT}">${botBack()}</g>

<g class="dm-desk">
  <rect class="dm-desk-top" x="18" y="77.6" width="114" height="5.4" rx="1.6"/>
  <rect class="dm-apron" x="21" y="83" width="80" height="5"/>
  <rect class="dm-desk-leg" x="23" y="88" width="4" height="24"/>
  <rect class="dm-pedestal" x="100" y="83" width="28" height="29"/>
  <path class="dm-drawer" d="M103 86h22v10.5h-22zM103 99h22v10.5h-22z"/>
  <path class="dm-knob" d="M112.5 91.2h3M112.5 104.2h3"/>
</g>

<g class="dm-keyboard">
  <rect x="53.5" y="74.4" width="25" height="3.4" rx="1"/>
  <path class="dm-keys" d="M56 76.1h20"/>
</g>

<g class="dm-bot dm-me" transform="${BOT_AT}">${botArms}</g>

<g class="dm-helper" transform="translate(138.4 111.6) scale(.6)"><g class="dm-hop">${robotSvg}</g></g>

<g class="dm-bubble dm-b-alert"><path class="dm-bubble-shape" d="M88 5.5h12a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4h-8.5l-5 4.5l1-4.6a4 4 0 0 1-3.5-3.9v-8a4 4 0 0 1 4-4z"/><path class="dm-bang" d="M94 9.6v5.4M94 18.2h.01"/></g>
<g class="dm-bubble dm-b-done"><path class="dm-bubble-shape" d="M88 5.5h12a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4h-8.5l-5 4.5l1-4.6a4 4 0 0 1-3.5-3.9v-8a4 4 0 0 1 4-4z"/><path class="dm-bubble-tick" d="M89.6 13.6l3 3 5.6-5.8"/></g>
<g class="dm-bubble dm-b-think"><circle class="dm-bubble-shape" cx="85.5" cy="27.5" r="1.5"/><circle class="dm-bubble-shape" cx="89" cy="23" r="2.2"/><rect class="dm-bubble-shape" x="88" y="4.5" width="24" height="14" rx="7"/><path class="dm-dots" d="M94.5 11.5h.01M100 11.5h.01M105.5 11.5h.01"/></g>
<g class="dm-bubble dm-b-sleep"><text class="dm-z dm-z1" x="84" y="29">z</text><text class="dm-z dm-z2" x="91" y="20">z</text><text class="dm-z dm-z3" x="99" y="10">z</text></g>
</svg>`;
}

/** Plant stage from tasks finished: 0, 1, 3, 6, 10. */
export function plantStage(tasks: number): number {
  if (tasks >= 10) return 4;
  if (tasks >= 6) return 3;
  if (tasks >= 3) return 2;
  if (tasks >= 1) return 1;
  return 0;
}

const STEM = [5, 11, 18, 25, 29];

/** Leaves as [height along stem, side]. Each stage adds to the last. */
const LEAVES: Array<Array<[number, 1 | -1, number]>> = [
  [[4, -1, 0.55], [4, 1, 0.55]],
  [[6, -1, 0.8], [9, 1, 0.8]],
  [[6, -1, 0.85], [9, 1, 0.85], [14, -1, 0.8], [16, 1, 0.7]],
  [[6, -1, 0.9], [9, 1, 0.9], [14, -1, 0.85], [17, 1, 0.85], [21, -1, 0.75], [23, 1, 0.7]],
  [[6, -1, 0.9], [9, 1, 0.9], [14, -1, 0.85], [17, 1, 0.85], [21, -1, 0.8], [24, 1, 0.75]],
];

export function plantSvg(stage: number, prevStage: number): string {
  const h = STEM[stage];
  const top = 99 - h;
  const prev = prevStage >= 0 ? LEAVES[prevStage].length : LEAVES[stage].length;
  const leaves = LEAVES[stage]
    .map(([at, s, k], i) => {
      const y = 99 - at;
      const isNew = i >= prev && prevStage >= 0 && stage > prevStage;
      return `<path class="dm-leaf${isNew ? " dm-new" : ""}" style="--i:${i};transform-origin:${s < 0 ? "100%" : "0%"} 100%" d="M12 ${y}c${3 * s * k} ${-0.6 * k} ${7 * s * k} ${-3 * k} ${8.4 * s * k} ${-7.4 * k}c${-4.6 * s * k} ${-0.6 * k} ${-7.4 * s * k} ${2.6 * k} ${-8.4 * s * k} ${7.4 * k}z"/>`;
    })
    .join("");
  const flower =
    stage === 4
      ? `<g class="dm-flower${prevStage >= 0 && prevStage < 4 ? " dm-new" : ""}">${[0, 72, 144, 216, 288]
          .map((a) => `<circle cx="${12 + 2.6 * Math.sin((a * Math.PI) / 180)}" cy="${top - 2.6 * Math.cos((a * Math.PI) / 180)}" r="2.2"/>`)
          .join("")}<circle class="dm-flower-heart" cx="12" cy="${top}" r="1.5"/></g>`
      : "";
  return `<path class="dm-stem" d="M12 99.5Q13.4 ${99 - h / 2} 12 ${top}"/>${leaves}${flower}
<path class="dm-pot" d="M5.4 101.6h13.2l-1.7 10.4h-9.8z"/><rect class="dm-pot-rim" x="4" y="99" width="16" height="3.4" rx="1"/>`;
}
