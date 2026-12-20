# rings-step2: the join carries a juggle, and the partners' distance decides (Simulation, 2026-12-21)

Game Design's bounds on rings step 1 (rulings-2026-12-19 section 9.7 as re-ruled on 21 December, and rulings-2026-12-20 section 8), with Camera's split distances. Rings stay off by default (`data/fight/rings.json`): with them off a match is the same to the bit.

Cut on fb4a2c310. It applies on 3273618aa. Gates: `docs/sim/runs/fb4a2c310/rings-step2/gates.txt`.

## The patch

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `rings-step2.patch` | 4dcfe6f2 | `sim/core/rings.gd`, `state.gd` (four stage fields), `stage.gd` (their hash), `sim/core/tools/rings_check.gd` (rows), `data/fight/rings.json` (Camera's numbers), `docs/architecture/rings.md` | Simulation's |

No grant: the data file's shape doesn't change, and rings_check already runs in CI. It applies with `git apply`; 0 CR bytes.

## 2a: a join carries a juggled body across

Step 1 refused a join while a body was juggled. In two-seat Pile-On a juggle is nearly always in the air, so the wait could hold the split open. Now the join carries it:
- In the air, its arc starts again where it truly stands on the joined line, at its height and with its speed at that point of the arc, turned if the lines run opposite ways (`SimRings._carryArc`). The hang's pace, its forecast landing and its counts run on, since the path is the same.
- Lying, or in a slam's straight fall, its place is all it has.
- Any carried body's depth speed now turns with the line too, as its speed along it always did.

## 2b: the partners' distance decides

- **The two players' true distance** (each fight's first body, depth and all) decides, not the fights' nearest bodies, which flit. Online and on LAN there's no split (section 8), so the distances stand for where a local split would open and merge.
- **Camera's numbers:**
  - `partGap` 3,800: just past the widest split-line setting's open (its floor, about 3,720 along the line at tier 1), so a local picture is always split before the rings part.
  - `rejoinGap` 2,100: just inside the widest setting's merge (about 2,170).
- **The rejoin starts** when the partners are within `rejoinGap` plus their current closing speed times the rejoin's ease for the angle between the lines: the angle at the ring's rate plus its ramps, at most about 3.3 s. No lead while they fly apart, and never from farther than `partGap`, so a finished join can't part at once.
- **Once started, a rejoin finishes,** and the rings part again only at `partGap`, so they can't flicker. That was already so in step 1.
- **Counts for QA** (hashed with the rings on): `rejoinStarts`, `rejoinJoins` and `lateJoins`, the rejoins that joined with the partners already nearer than `rejoinGap` (accepted online; locally the picture's merge waits). Section 9.7's rows read them: rejoins started and undone, 0; late joins, reported.

## Gates

All passed. The record is `docs/sim/runs/fb4a2c310/rings-step2/gates.txt`.

**rings_check** (the final build, main's data and Orb's state):
- **The juggled join:** the rings join with the body in the air (tick 210). Its motion runs on through the join within 0.17 units a tick, and it lands at tick 405 against a forecast of 406.
  - On HEAD's code the row fails: the join waits on the juggled body, and in this match it never comes (the body lies juggled on the ground, with no director to end its juggle).
  - Its negative control is caught: the arc left in the old line's numbers jumps 2,904 units, and the landing is 21 ticks off.
- **The partners' distance:**
  - the rings part with the partners 4,300 apart though the fights' nearest bodies are 100 apart;
  - a rejoin waits 90 ticks with the partners standing 3,202 apart, between the merge and the parting;
  - closing at 1,200 units a second, the rejoin starts at once, 3,188 apart;
  - once started it joins 105 ticks later, though the partner turns and flies away;
  - started 1, joined 1, late 0.
- Step 1's rows still pass, the tap's among them (39 ticks in main's data, 64 in Orb's state).

**With the switch off, every hash is HEAD's** (the build before Camera's numbers and the partner helper, which run only with the rings on):
- the cross-machine hash trace, 306 lines, in main's data and in Orb's state;
- 13 AI matches (1v1 and 2v2): no key, off and locked all give HEAD's hashes, and locked never parts.

**The rest** (the same build):
- all 14 steps of CI's godot-sim job, fights_check among them;
- parity 90 ok, golden passed; determinism; replay_xproc and its negative control;
- load_split and its negative control; juggle_check;
- the 2v2 rollback runs (fights2, its negative control, and the trade).

**The CI data job:** all 43 steps pass on b92059d15 with the patch, the two-fighter ratchet included. A first cut named `fighters[0]` twice for the partners and raised it from 365 to 367; the final one uses step 1's own partner helper.

## Not in step 2

Step 1's list stands: the split picture (Rendering, Camera), bodies hitting bodies, Pile-On co-op (the pack's split by mark), the director's stored places at a join, and Up's two values from Controls.
