# docs/production: Production Operations

The plan's paperwork, so the Executive Producer can steer and Orb can see where the project is. Owner: Production Operations (the Executive Producer is the only source of status and the only one who commits).

| Page | What it is | Who changes it |
| --- | --- | --- |
| [milestones.md](milestones.md) | **The page Orb opens.** Which milestone (A1 to A6) the project is in, what is left, what could move the date, Orb's decisions. Generated | Rebuilt from status.json |
| [milestone-rows.md](milestone-rows.md) | The full table: every row of every milestone, with what it needs. Generated | Rebuilt from status.json |
| [status.json](status.json) | The one input the status comes from: row statuses with their commit or report, the switch-row count, the decisions, the added items | Production Operations, from the EP's status messages |
| [change-control.md](change-control.md) | One rule: each new ask of Orb's is tagged next copy, alpha or after alpha | Production Operations; the EP records each tag |
| [ideas-log.md](ideas-log.md) | Where ideas wait, mostly those tagged after alpha | Whoever the EP asks to log one |
| [alpha-bar.md](alpha-bar.md) | What alpha means now: the definition and exit lines, each marked and given a state with evidence | Production Operations; each director confirms its rows |
| [next-copy.md](next-copy.md) | What the next copy carries, what blocks it, who has it | Production Operations |
| [risk-register.md](risk-register.md) | The Alpha push's risks: owner, early sign, guard; what happened; the old rows' fates | Production Operations |
| [backlog-draft.md](backlog-draft.md) | Draft of the single backlog keyed by register id (the EP owns it). Generated | Rebuilt from status.json |
| [token-record.md](token-record.md) | Draft of the weekly token record (the EP owns it) | Production Operations, from the EP's figures |
| [done-tests.md](done-tests.md) | Draft of the "done test" for each Alpha feature (the EP owns it) | Production Operations |
| tools/ | build-tracker.mjs (builds the three generated pages and checks them), check-pages.mjs (checks the hand-written pages), milestone-data.mjs (the path's goals and exit lines) | Production Operations |
| runs/ | Saved check output, one folder per commit, as the playbook's CD-22 asks | Production Operations |

## Every two days (the EP sends status)

1. Edit status.json: each row that moved gets its status and its commit (landed) or report (reported); add the new switch-row count; note the date in `asOf`.
2. Try the change first if unsure: `STATUS_FILE=<a copy> node docs/production/tools/build-tracker.mjs --check`.
3. Run `node docs/production/tools/build-tracker.mjs`. It rewrites the three generated pages and prints its checks; every one must pass (a landed row without a commit id fails, for example).
4. Save the output under docs/production/runs/<sha>/ when the EP commits.

## Standing rule: no ask of Orb's goes missing (EP, 13 December)

At each pass, read what has been added to docs/ep/vision.md since the last one. Every new set of Orb's words gets a row (in the register, or an added item in status.json) with the words quoted and an honest state, or a line here saying why not. Adding a row is not a promise to build it. Read up to: 21 December 2026 (as the stand-in's alpha page quotes it; vision.md's newest entry is 19 December).

Words with no row, and why: side-to-side dodging as a tactic (18 December) is something Orb ruled out, not an ask (ADR 0014). Adaptive music with fighter motifs and 3D character models (21 December) are after alpha by the stand-in's guess, untagged, with no row yet (alpha-bar.md). The roster's shape language (21 December) is tagged after alpha by the EP, with no row. A dozen interpretations of each of the first four, and a cel-shading brief (21 December), are Art's and Research's, untagged, with no row.

No Godot, no browser, no dependencies: Node only.

- `a2-row-mapping-draft.md`: A2 rows against commits, ruled by the EP.
- `a2-sprint-proposed.diff`: the first draft of section 2a for the A2 sprint page, since applied; the section on that page is the current one.
- `np-status.md`: **the next pre-alpha copy on one page, for Orb** (landed, parked, in progress, not started, the bar). Updated at each check-in.
- `path-to-alpha-2026-12-13.md`: one page, what stands between main and a friend holding the alpha, split by who can do it.
- `parks-to-clear.txt`: parked folders proved landed, one path a line, for the EP to archive.
- `pending-parks-2026-12-11.md`: every entry under docs/*/pending against main (landed with its commit, live, partly, stale, notes), for the EP, who clears the folders.
- `next-jobs-2026-12-01.md`: the A2 exit rows still red with an owner, and ranked next jobs per idle director, for the EP (not for Orb).

## Lanes (added 2026-11-28)

`status.json` holds `lanes` (the package, fight and look lanes: item, what, owner, state, evidence, held mark), `landed` (landings with commits) and `history` (dated EP status messages, kept but not rendered; only `notes` reach the pages). Update a lane row there and rebuild. A held row appears only on milestone-rows.md.
