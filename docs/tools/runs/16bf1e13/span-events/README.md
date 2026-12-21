# The G21 span from a saved match file (Tools, 2026-12-21)

For the EP, step a2 of `docs/tools/scene-comparison-plan.md` (Legal's RL-463). One patch, `span-events.patch` (sha1 9061bab6; new `tools/flash/span_events.gd`, one step in `ci.yml` beside the Match events step, and the plan's two lines updated; applies on today's tree; 0 CR bytes by node count). Frozen until you commit it. **No runner needed to build it, and no dispatch.**

## What it does

`bash tools/godot-run.sh --path . --script res://tools/flash/span_events.gd -- --file=<solo-...-save.json> [--min-ticks=18000]` replays a saved match file (the data and every checkpoint held, as `match_events.gd` does), steps it once more to read its events (the two must end on the same state), and prints **the span in ticks and each moment with the tick it was first seen**:

- the moments, from Encounter's names (all fx events of type `cue`): **juggle** = `horde_break`, **slam** = `horde_slam`, **charge to full** = `horde_charge` with text `release` and source `3`, **beam** = `beam_fire` or a `beam_outcome`, **building hit** = `building_hit`, **crater** = `crater`; a juggle's catch (`juggle_send`, text 2 or more) is noted;
- the body kinds: a kind has **arrived** (`horde_arrive`, its text the kind) and has **broken** (`horde_break`, its source the kind); a kind that arrived and never broke is a finding;
- the span: **from the first frame, at least 18,000 ticks, then until the last moment was first seen, at the latest the 43,200-tick backstop**; a moment missing, or a kind that arrived and never broke, is a **FINDING**, never a pass; and the last line says the reading claims nothing for later minutes or waves.

Exit 0 complete, 1 a finding, 2 the file would not reproduce. It reads only and prints nothing from the program: **the program that made the recording stays the one a friend gets.**

## Checked

- `span_events.gd --self-test` (9 checks, run on a clean clone, a headless Godot, one process): events named from made ones (and the break's own send, a charge's start and a charge below full name nothing); the span from made lists (the last moment's tick when past five minutes, five minutes when it is not, the findings, a match shorter than five minutes is not complete); a short Pile-On match of the computer against itself recorded, saved, read back and shown to give the same events; a damaged file refused. In CI with `gate.mjs --verdict` ("SPAN EVENTS CHECK: N check(s) failed").
- `check-workflows`, `check-workflow-shell`, `check-workflow-paths`, `lint-godot-launch` (24 against 24), `check-scripts-table` ok.

## Open (said in the plan, not decided here)

- **"A body of each kind that has appeared so far"** is read as: a kind that **arrived** must also have **broken** at least once in the span. If Legal means arrived only, the break condition is one line to drop.
- `horde_arrive`'s text as the kind is Encounter's naming (`SimHorde.KINDS`); I read it from `sim/director/horde.gd` line 331, not from a run.
- The Pile-On beam: a beam by a Pile-On seat is read as `beam_fire` or `beam_outcome` like the duel's; the probe's recording did not show whether a seat's beam sends them.
