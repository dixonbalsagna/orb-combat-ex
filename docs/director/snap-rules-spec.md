# Snap rules: the spec for when the well reaches main

Encounter, 2026-12-01. This is paper only. The EP's call: no park on the S2 scratch patches (`docs/sim/s2/s2-core*.patch` and `docs/director/s2/s2-dir.patch`, on 4c284b84, "never to land"). This page names the hooks snap-rules needs and the rows that prove it, so it can be one park once the well is on main.

The rulings are Game Design's, from `docs/design/gravity-well-reading.md`, section "Research's three questions" (2026-12-01).
- **Golden** marks a change that moves the sim and goes in a golden window.
- **(G)** is Game Design's first value.

## What the well brings, and what snap-rules adds

S2's code is used as the reference shape. Any of it can change on its way to main, and the hooks below are written against what it does, not its exact lines.

What the well brings:
- **SimWell (sim/core):**
  - a fighter's well radius, `wel.r`;
  - the zone A stands in against D's well (`IN`, `EDGE`, `OUT`), with `zoneNow`;
  - `heldAway(f, o)`, which reads the stick as held (main's `f.heldMx` and `heldMy`). It is "away" when the stick is held past `draw.awayDead` and its part away from the rival is at least `draw.awayShare` of it.
- **well.json:** `snap.enabled`, `floorSpeed`, `maxStepBh`, `outrun` and `graceTicks`, plus the size, zones, draw and close blocks.
- **DirBands (S2's director side):**
  - `pressBand(S, A, D)`: inside D's well or on its edge, a press reads the middle band, otherwise the far band.
  - `begin` turns the middle band's lunge into the snap, at the faster of 4,000 and flat out for the level, never more than `maxStepBh` a tick.
  - The approach then homes as today's does: `DirBands.tick` re-aims `f.rush.off` at the rival every tick, with no limit.

Snap-rules changes three things.

### 1. The snap follows at most `trackMax`, and a slip commits it (golden)

- **Data:** `well.json` `snap.trackMax`, 1.5 body heights (G).
  - It's a new key, so it needs a Tools line in `fight-well.schema.json` (a number of at least 0) and a fixture case. That lands with the park, or before it.
- **The anchor.** When the snap starts moving (`_startRush`, after its crouch), it records where its end point is then: the rival's place plus the end offset.
  - It needs two numbers per fighter, carried until the approach ends.
  - **Preferred:** director-owned slots (`DirInterrupt` or brawl slots), rounded to whole units, so no core field is added.
  - **Otherwise:** two fields on `SimState.Rush`, which is a Simulation grant and must be hashed.
  - The approach also carries a `SNAP` bit in `APPR_REQ`, the next free bit after `FREE` (1 << 9), so later ticks know it's a snap.
- **The cap.** In `DirBands.tick`'s re-aim (the `if o != null:` block), on a snap:
  - the new end point's drift from the anchor is held to `trackMax` × BH;
  - along the street it's measured with `SimWrap.sdx` (b minus a, shortest arc), and in height it's measured plainly;
  - it's capped as a length, not per axis, so a diagonal drift isn't allowed more than a straight one.
  - Tier needs no new number: a faster snap is a shorter flight, so less drift.
- **The commit.** The snap stops following if the defender does either of these while it flies (after its crouch, before its engage):
  - presses his dodge. Outside an exchange that's `DirInterrupt.dodgeCancel` with `ex == null`, which calls `DirBands.cancel` for him;
  - presses LT. That's the manoeuvre bit, `SimStance.MANOEUVRE` (8), where `DirZip` reads LT's press.
  - A new `DirBands.snapCommit(S, D)` is called from both places. For each rival snapping at D, it turns the rush into a point rush at the end point it had reached (`tgt` null, `px`/`py` set, depth kept), and sets a `COMMIT` bit.
  - A commit is one-way, and it's fed: "SNAP COMMITTED, he slipped it".
  - Holding LT from before the snap started is not a press, so it doesn't commit.
- **The miss.** The ruling names the row but not what a miss does, so this needs Game Design.
  - At the engage (`left == 0`), today's approach always starts the exchange "against the rival as he now stands".
  - With a cap or a commit, the attacker can arrive with the rival out of reach.
  - **Proposal:** if the rival is further than `engageBh` + `snap.missSlackBh` (G? 1.0) from the attacker at the engage, the exchange doesn't start. `drop(S, A, "the snap missed")`, a fed line, and a `snap_miss` cue for Animation, VFX and Audio.
  - **Not proposed:** a new recovery or punish window for the miss. That's a combat-feel decision, with Combat's and Game Design's word.

### 2. With the stick held away, a press in the well doesn't snap (golden)

- **The hook:** in `DirBands.pressBand`, when A is in D's well or on its edge and `SimWell.heldAway(A, D)`, the press reads the far band. `begin` then never sees it, and `farPressNow` plays it as the far tap (call 6).
  - It's the same "holding away" the walk-out reads (S2's `DirBrawl._heldAway`). One rule, one place.
  - With the stick at rest or toward him, nothing changes: the press snaps whichever way A faces, and turns him to do it.
  - It's fed: "HELD AWAY, a far tap inside the well".
- **Two cases need Game Design's word,** because the far tap can still bring the fighter round:
  - **(a)** If the rival is taunting, a far press answers the taunt with a meet, and both rush to the middle. Proposal: held away, the press doesn't meet. It plays the far kit, so the row holds without exceptions.
  - **(b)** Held past the taunt's window, the button turns the taunt into a charge that flies in. That's the player's own later choice (the hold), so the row counts it separately and doesn't fail on it.
- **The computer:** its presses go through the same `pressBand`, so it obeys the same rule with the stick it sets. No AI change, but QA's re-read should show the computer's snaps a minute holding steady.

### 3. A draw-0 third arm (a trial probe switch, not golden)

- **A probe switch,** not data: draw 0 as the trial's third arm beside "rest" and "capped" (`well.json` `draw.mode` "off", or `draw.cap` 0).
  - It's a QA batch arm, applied in the batch tree only, the way QA's five switches are.
  - If the well's own `draw.mode` "off" already does this, there's nothing to build.
- **The pre-set (Game Design):** if draw 0 keeps time inside the well a minute and re-closes by press a minute within 10% of the draw in silence, the draw goes to 0.

## The rows

These run on QA's blocks with the well on, by level and tier, before and after. QA's reader picks up the snap cues through `zz_` probe counters, as brink-close's batch did.

| Row | Target | How it's counted |
| :--- | :--- | :--- |
| Snaps that miss a defender who made no dodge and pressed no LT | under 10% | A snap's engage with the rival beyond engageBh + missSlackBh, with no commit on that snap |
| Snaps slipped by a dodge or LT | reported by level and tier | Committed snaps, and the share of them that missed |
| A press with the stick held away turns its fighter | 0 cases | From the press to the end of its far tap (taunt start or no taunt), `f.face` never changes. Case (b)'s held charge is counted on its own line |
| Snaps a minute, with the stick not held away | unchanged within noise | Before and after, the same seeds |
| Draw 0 against the draw in silence | Game Design's 10% pre-set | Time inside the well a minute, re-closes by press a minute |
| The golden | moves only on snap presses | The parity check, with every moved row tied to a snap or a held-away press |

## Checks the park adds

`sim/director/tools/snap_rules_check.gd`:
- A tier-1 snap at 15 bh against a rival drifting 1.0 bh connects. At 2.5 bh of drift it misses.
- The rival dodges mid-snap: the snap commits on that tick and stops following.
- LT held before the snap: no commit.
- A press with the stick held away at 10 bh inside the well: no snap, the far tap, `face` unchanged.
- The same press with the stick at rest: a snap, and it turns him.
- Tier 4 crosses 20 bh in 11 ticks with the cap. The well's `maxStepBh` is never broken.

The two-fighter ratchet stays clean: the hooks read `DirBrawl.rivalOf` or the snap's own `tgt`, never `fighters[0]` or `fighters[1]`.

## Owners

- **Encounter:** `sim/director/bands.gd`, `sim/director/interrupt.gd` and `zip.gd` (the two commit calls), the check.
- **Simulation:** `well.json`'s `trackMax` (and `missSlackBh` if ruled). Also two `Rush` fields, only if the director slots won't do.
- **Tools:** the schema lines and fixtures.
- **Game Design:**
  - what a miss does;
  - `missSlackBh`;
  - cases (a) and (b) of rule 2.

## Not covered

- Whether the S2 well lands at all, and in what shape. That's Simulation's and Game Design's.
- If the well lands with its press band in a different place, rule 2's hook moves with it. The rule doesn't change.
