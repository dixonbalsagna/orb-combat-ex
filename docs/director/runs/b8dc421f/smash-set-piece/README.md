# A planned smash reaches its building

Encounter, 22 December. Game Design's `docs/design/rulings-2026-12-21.md` section 2, points 1 to 3. For Orb's copy: buildings, roofs and mountainsides only (the EP, 22 December). Point 4, a partner's blow driving a smash on, waits for co-op's C1.

**What the player sees.** In Pile-On, when a heavy blow sends an enemy at a building, it now gets there. Before, the next mash caught it out of the air a few ticks later.

**No switch of its own.** It acts only with the juggle on (Orb's build) or, for points 2 and 3, with the walls or the building meeting on. Main has all three off, so main plays the same to the bit.

## What it does

1. **A set piece can't be caught until it arrives.** The kinds are a list in data: `data/director/launch.json` `setPieces`, with BUILDING SMASH, ROOF SMASH and MOUNTAINSIDE.
   - The window opens where it ends: out the far side of a building it went through, lodged in it, bounced, stopped or landed. The juggle's six hits and its clock start there.
   - A press during the flight goes where it would with no body there.
   - UPPERCUT and DRIVE DOWN (the planner's name for the ruling's SLAM DOWN) keep today's first catch.
2. **With the meeting on, a building smash is planned by what its arrival does.** `SimMeet.decide` reads it at the speed the plan arrives at, at the first face on its path. A plain stop or a glance is never planned. The weights are mine, in `launch.json` `meetPlan`: through 8, embed 5, bounce 2, added to the plan's score.
3. **With the walls on and the meeting off, a smash with another face in its way isn't planned.**

Points 2 and 3 are in the shared launch planner, so they also act in duels when the walls or the meeting are on.

## The patches

Cut from main at b8dc421f9. **All three land together.** Without the grant, the schema and the check-scripts ratchet fail the data job. Without the row, `horde_check` part c fails on Orb's data (below).

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `smash-set-piece.patch` | `sim/director/horde.gd`, `launch.gd`; `data/director/launch.json` (`setPieces`, `meetPlan`); `sim/director/tools/set_piece_check.gd` and `smash_probe.gd` (both new, with their `.uid`) | Encounter's |
| `t43-row.patch` | `sim/director/tools/horde_check.gd` only: T43's rule and its staged rows. With it applied the file's sha1 is `6329660c1a95862879041bec01258590ca64bffb` (LF); before it, `7a055df0eb1b7d3b96d8c686f8edc00c0ba5cece` | Encounter's |
| `grant-tools-schema-ci.patch` | `tools/schemas/director-launch.schema.json` (`setPieces`, `meetPlan`); `.github/workflows/ci.yml` (`set_piece_check --ci`, in the Pile-On job) | **Tools' (a grant)** |

## Checked

On b8dc421f9 with both patches. "Orb's state" is 60 keys set by `tools/orb-state.mjs`.

| Gate | Data | Result | Run |
| :--- | :--- | :--- | :--- |
| Golden and replay parity | main's | Passes. **The golden doesn't move** | t-parity |
| Off-hash: 12 matches that really play, beside a clean tree | main's | The same on every one | t-play, s3-cbplay |
| The new check, short form (`set_piece_check.gd -- --ci`) | Orb's state | 0 failed. 12 of 12 smashes arrive in each of three set-ups. With the rule off, 8 of 12 are caught first | t-setci |
| `horde_check --trial`, part a | Orb's state | 176 checks, 0 failed. Check file `7a055df0`, as on main | t-horde-a |
| `horde_check --trial`, part b | Orb's state | 95 checks, 0 failed. Check file `7a055df0`, as on main | t-horde-b |
| `horde_check --trial`, part c, first | Orb's state | 191 checks, **1 failed: T43 seed 5.** Check file `7a055df0`, as on main | t-horde-c |
| `horde_check --trial`, part c, again | Orb's state | 197 checks, 0 failed (the six more are the staged rows). Check file `6329660c`, with `t43-row.patch` | t-horde-c2 |
| Data job, 46 steps | | 0 failed | datajob |
| The new check, full form | Orb's state | **Not run** | |

- **Small numbers.** The short check stages 12 smashes a set-up, 10 at buildings and 2 at roofs. No first catch came after a smash through a standing building in it, so that row had nothing to judge.
- **In play** (`smash_probe.gd`, six Pile-Ons of 7,200 ticks, planet 7, both seats scripted, run s2-probe's "ruled" set on 12e75f443, whose `sim/` and `data/` are the same as b8dc421f9's): 17 of 17 planned smashes reached their building or roof. Nobody caught one again after it arrived. The scripted seats always fly at the nearest standing enemy, so that says nothing about how a person plays.
- **MOUNTAINSIDE was never picked** in any run, so its part of the rule is unproved.

## T43, the row that failed

**The moment** (seed 5, tick 1282): player 1 let go a press at a juggled body on the very tick its juggle ran out. The press named a low kick and the body's record took it. Later in the same tick the body went down, and its record went with it. T43 read the record after the tick and found it empty.

**It isn't the smash's.** The smash only made that match play out differently. On clean main in Orb's state, the same press staged on purpose does the same thing: a move named, an empty record (t43main).

**The game stays as it is.** The body is gone, so the blow lands on nobody and is said as a miss.

**The row now says that.** A press on the tick its body goes down must find an empty record, and that blow must never land. Every other press must match its record, as before. Neither rule allows a miss by count.

| Read | Tree | Result | Run |
| :--- | :--- | :--- | :--- |
| Staged: a press on the tick its body goes down, and one as the window opens | the smash; clean main | The first names a move, finds an empty record and misses. The second matches its record and lands. The same on both | t43n, t43main |
| Staged: one seat's blow breaks a body on the tick the other presses at it, both ways round | the smash; clean main | The press is taken and names no juggle move. One tick later it names one, and the record holds it | t43n, t43main |
| T43 over 12 seeds (1 to 12) | the smash | 0 failed. 2,082 presses read, 2 of them on that tick, and neither landed | t43n |
| T43, seeds 5 and 9 | clean main | 0 failed | t43main |
| One record wiped on purpose | the smash | **Fails,** as it must | t43neg |

## Left out on purpose

CLIFFSIDE, PROP SMASH and TREE LINE are caught as today. Game Design wants them to arrive too (`rulings-2026-12-22.md` sections 2 and 6), but the planner sends most of them where they can't reach: 16 of 52, 8 of 35 and 0 of 30 arrived in six matches with nobody able to catch them. That's the next piece of work. Adding one later is a word in `setPieces` and its schema, plus its own arrival rule in `horde.gd`.
