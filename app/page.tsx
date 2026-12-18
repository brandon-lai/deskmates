import { Hero } from "@/components/hero"
import { StatePicker } from "@/components/state-picker"
import { DesktopCorner } from "@/components/desktop-corner"
import { GitHubMark } from "@/components/github-mark"
import { buttonVariants } from "@/components/ui/button"
import { DOWNLOAD_URL, REPO_URL } from "@/lib/site"

const LOGS = [
  { who: "Claude Code", paths: ["~/.claude/projects", "~/.claude/sessions"] },
  { who: "Codex", paths: ["~/.codex/sessions"] },
  { who: "Copilot CLI", paths: ["~/.copilot/session-state"] },
]

const HABITS = [
  {
    term: "Put it anywhere",
    detail:
      "Drag the shelf by the wood or by any cubby. It sits on the desktop under your windows, on every Space.",
  },
  {
    term: "Click a robot",
    detail:
      "Its card opens: what you asked, its plan with the step it's on, what it's thinking and its last few steps, under a one-line summary of what it's doing now. Press Escape or click away to close it.",
  },
  {
    term: "Right-click the shelf",
    detail:
      "Pick a size, day or night, keep it above your windows, or turn file names off before you take a screenshot. The same menu lives in the menu bar, with every agent listed.",
  },
  {
    term: "It rests when hidden",
    detail:
      "When windows cover the shelf, every animation stops. It only works while you can see it.",
  },
]

export default function Home() {
  return (
    <>
      <main className="px-2 pt-2 sm:px-4 sm:pt-4">
        <Hero />

        <div className="page">
          <section aria-labelledby="looks-up" className="section">
            <StatePicker>
              <div className="section-head">
                <h2 id="looks-up">When it needs you, it looks up.</h2>
                <p>
                  Each deskmate acts out what its agent is doing: typing,
                  reading, running a command, thinking. When an agent stops for
                  your permission or asks a question, its robot stands up, looks
                  out of the screen and waves. You can tell who&rsquo;s stuck
                  from across the room.
                </p>
                <p>And every finished task grows the plant on its desk.</p>
              </div>
            </StatePicker>
          </section>

          <section aria-labelledby="privacy" className="section split">
            <div className="section-head">
              <h2 id="privacy">It only reads what your agents write.</h2>
              <p>
                Your agents already keep a log of every session on your Mac.
                deskmates watches those files, checks which agents are still
                running and turns the newest lines into a pose. It adds no
                hooks, changes no settings and never touches the network.
                Nothing leaves your Mac.
              </p>
              <p>
                On macOS 26 with Apple Intelligence turned on, each card&rsquo;s
                summary is written by Apple&rsquo;s on-device model, so that
                stays on your Mac too. Without it, the summary is put together
                from the log.
              </p>
            </div>
            <dl className="logs">
              {LOGS.map((l) => (
                <div key={l.who}>
                  <dt>{l.who}</dt>
                  <dd>
                    {l.paths.map((path) => (
                      <span key={path} className="tape">
                        {path}
                      </span>
                    ))}
                  </dd>
                </div>
              ))}
            </dl>
          </section>

          <section aria-labelledby="living" className="section split">
            <div className="section-head">
              <h2 id="living">It lives on your desktop.</h2>
              <p>
                A small shelf in a corner of your screen, there when you glance
                over and quiet when you don&rsquo;t.
              </p>
              <DesktopCorner />
            </div>
            <dl className="habits">
              {HABITS.map((h) => (
                <div key={h.term}>
                  <dt>{h.term}</dt>
                  <dd>{h.detail}</dd>
                </div>
              ))}
            </dl>
          </section>

          <section aria-labelledby="install" className="section split">
            <div className="section-head">
              <h2 id="install">Set it up in a minute.</h2>
              <p>
                deskmates is free and open source, for macOS 14 or later on
                Apple silicon and Intel.
              </p>
              <a
                href={DOWNLOAD_URL}
                className={buttonVariants({
                  size: "lg",
                  className: "mt-2 self-start",
                })}
              >
                Download Deskmates.dmg
              </a>
            </div>
            <div className="grid gap-10">
              <ol className="steps">
                <li>
                  <h3>Drag it to Applications</h3>
                  <p>
                    Open Deskmates.dmg and drag Deskmates into the Applications
                    folder.
                  </p>
                </li>
                <li>
                  <h3>Let macOS open it</h3>
                  <p>
                    deskmates isn&rsquo;t notarized by Apple yet, so the first
                    launch is refused. Open System Settings &rsaquo; Privacy
                    &amp; Security, scroll down and click Open Anyway. Or run
                    this in Terminal:
                  </p>
                  <pre className="command" tabIndex={0}>
                    <code>
                      xattr -dr com.apple.quarantine /Applications/Deskmates.app
                    </code>
                  </pre>
                </li>
                <li>
                  <h3>Start an agent</h3>
                  <p>
                    Run Claude Code, Codex or Copilot CLI in any terminal. Its
                    deskmate sits down at a desk as soon as the session writes
                    its first line.
                  </p>
                </li>
              </ol>
              <div className="grid gap-3">
                <h3>Or build it yourself</h3>
                <p className="text-muted-foreground">
                  You&rsquo;ll need Node 20 or later and Xcode 16 or later.
                </p>
                <pre className="command" tabIndex={0}>
                  <code>{`git clone ${REPO_URL}\ncd deskmates && npm install\nmac/scripts/bundle.sh`}</code>
                </pre>
              </div>
            </div>
          </section>
        </div>
      </main>

      <footer className="page">
        <div className="footer">
          <p>
            MIT license. The robots were first drawn for{" "}
            <a href="https://brandon-lai.github.io">brandon-lai.github.io</a>.
          </p>
          <a href={REPO_URL} className={buttonVariants({ variant: "ghost" })}>
            <GitHubMark />
            brandon-lai/deskmates
          </a>
        </div>
      </footer>
    </>
  )
}
