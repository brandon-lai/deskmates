// The hero's wallpaper: static clouds by day, static stars by night. Nothing
// here moves; the shelf is the page's one moving thing.

function rng(seed: number) {
  return () => {
    seed = (seed + 0x6d2b79f5) | 0
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed)
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}

const rand = rng(11)
const STARS = Array.from({ length: 46 }, () => ({
  x: Math.round(rand() * 1000) / 10,
  y: Math.round(rand() * 620) / 10,
  r: rand() < 0.18 ? 1.6 : rand() < 0.5 ? 1.1 : 0.8,
  o: Math.round((0.45 + rand() * 0.55) * 100) / 100,
}))

const CLOUD =
  "M26 52a17 17 0 0 1 3-34 25 25 0 0 1 46-9 19 19 0 0 1 31 12 16 16 0 0 1-2 31z"

export function Clouds() {
  return (
    <svg
      className="stage-clouds"
      viewBox="0 0 1200 640"
      preserveAspectRatio="xMaxYMin slice"
      aria-hidden="true"
    >
      <use href="#dm-cloud" transform="translate(880 64) scale(1.5)" />
      <use
        href="#dm-cloud"
        transform="translate(1050 200) scale(0.9)"
        opacity="0.7"
      />
      <use
        href="#dm-cloud"
        transform="translate(800 280) scale(0.6)"
        opacity="0.5"
      />
      <defs>
        <path id="dm-cloud" d={CLOUD} />
      </defs>
    </svg>
  )
}

export function Stars() {
  return (
    <svg
      className="stage-stars"
      viewBox="0 0 100 62"
      preserveAspectRatio="xMidYMin slice"
      aria-hidden="true"
    >
      {STARS.map((s, i) => (
        <circle key={i} cx={s.x} cy={s.y} r={s.r / 10} opacity={s.o} />
      ))}
    </svg>
  )
}
