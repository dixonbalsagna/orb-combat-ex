# The computer counts your holds since your last other blow, and steps back from a third of them

Encounter, 2026-12-16. Game Design's [rulings of 13 December, section 8, the last two parts](../../../design/rulings-2026-12-13.md) (e3b79242f, then the ruling of the 20%), on the EP's brief. It replaces the earlier `answer-chances` park (chances back to 0, 40 and 90 in a 5 s window), whose read stayed over 55%.

**Arm A is adopted: walking in with B wins 12 of 30 (40%) at Medium, inside Game Design's 35 to 55.** The kit player is a point up on today's count.

## What changes

With `grabCharge` on (Orb's copy), at Medium and Hard:
- **The count:** the computer's count of a player's holds on one hand is the holds since that player's last blow that wasn't a charge and touched (it hit, was guarded or was blocked). A charge on either hand doesn't reset it, and a match starts at none. The 5 s window goes.
- **At Medium,** a third of the answers that aren't a grab step back again: `holdOther.medium` from [1, 0, 0] to **[0.67, 0.33, 0]** (slip, give ground, guard). The chances stay main's 0, 30 and 60.
- **Easy** keeps its 7 s window and its answers. Hard's answer is a flat 0.95, so its count changes nothing there today.

## How it's built

- **The data:** `data/director/ai.json`:
  - `grabCharge.holdCount` by level: `window` or `since` (Easy `window`, Medium and Hard `since`);
  - `grabCharge.holdOther.medium`.
- **The touch:**
  - A brawl's blow knows whether it was a charge (B charged, or the stick at stage 2).
  - A planned exchange's blows are a charge's when a charge let go outside a brawl began it: a far charge's arrival, or one flown in from the middle band.
  - Where a melee blow lands (`DirMelee.strike`), a player's touching blow that wasn't a charge notes its live tick on the player.
- **The count** reads the hand's last three hold starts against that tick. Two new slots at the end of the computer-sees block are written only with `grabCharge` on, so main's state doesn't move. The data's hash does, as the next section says.
- It layers on [hold-kinds](../hold-kinds/), which the read ran with, as Game Design asked.

## The duel replays' hashes move, on purpose

**This park changes main's cross-process replay hashes, even with `grabCharge` off, and that is right.**
- Its data is in `data/director/ai.json`, the computer's skill data. Every duel's data hash (`DirData`) takes in that file's text.
- The new count and the step-back share change how the computer plays duels in Orb's copy, so they have to be in that hash. A replay recorded with other skill data mustn't pass as the same match.
- Nothing plays differently on main: the game reads them only with `grabCharge` on.

`replay_xproc_check` on main c7c4f233a with `hold-kinds` and this park, `grabCharge` off:

| | Main | With this park |
| :--- | :--- | :--- |
| Hard | 73ea32118c5d533a | 7bb089570b5f06ec |
| Easy | 95bcdab8c4e55050 | 4ad7b3eec012a253 |
| Medium | ea377f00d52091ca | a42ca0426d3d0f98 |

Parity's golden check still passes. `hold-kinds` alone changes code only, and moves no hash.

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `hold-count.patch` | Encounter | `brawl.gd`, `melee.gd`, `bands.gd`, `grab_charge_check` (5 rows), `data/director/ai.json`. Apply after `hold-kinds.patch` |
| `grant-tools.patch` | Tools | `grabCharge.holdCount` in `director-ai.schema.json`: each level `window` or `since`, required |

Both apply on main after `hold-kinds.patch`. `validate.js` passes the data, and refuses a mode that isn't one of the two.

## The read

Orb's state with §7's hold kinds and this count, Medium, seeds 1 to 30, QA's charge players and kit player. Each arm began by printing the values a Medium match used. Every hold the computer weighed was logged with its count, chance, draw and answer, and every charge's blow with whether it landed.

| | Won |
| :--- | ---: |
| QA's walk-in B, the 5 s window, 0/30/60, slips only | 24 of 30 (80%) |
| Walk-in B, this count, 0/30/60, slips only | 6 of 30 (20%) |
| **Walk-in B, this count, 0/30/60, a third give ground (arm A)** | **12 of 30 (40%)** |
| ... one light before each charge (reported, not gated) | 15 of 30 (50%) |
| The kit player, arm A | 11 of 30 |
| The kit player, today's count (the window) | 10 of 30 |

Arm A's live values: `grabCharge` on; Medium's `holdAnswer` 0, 0.3 and 0.6 in 300 ticks; `holdOther.medium` [0.67, 0.33, 0]; `holdCount.medium` since. Arm B (0/15/30) wasn't needed.

**Arm A, the walk-in player's 2,039 holds weighed:**
- 1,843 (90%) came third or later. The computer answered 1,158 (57%). Its first answer was a slip 492 times, a step back 197 times and a grab 200 times.
- **A step back was caught by the charge 177 times of 197:** the blow landed, 12 missed and 8 had no blow. Not one slipped charge's blow got through.
- Released charges that missed fell from 781 (slips only) to 565. Hits rose from 540 to 735.

**The kit player** won 2 seeds only with arm A and 1 only with today's count: up a point, so the 5-point line holds.

**The light-first pad** resets the count with each light that lands: 774 of its 1,678 holds were firsts. It wins 50%, under Game Design's 65% flag.

## The checks over both parks

On 649279c16 with `hold-kinds` (with the third kind) and this park applied, one Godot job at a time:

| Check | Main's data | Orb's state |
| :--- | :--- | :--- |
| `grab_charge_check` (`--ci`; Orb's `--trial --ci`) | 0 failed | 0 failed |
| `hold_answer_check` | 0 failed | 24 failed, the same lines as main without either park |
| parity (golden) | passed | |
| cross-process replays | passed, the new hashes above | |
| fights, rollback (trial), desync | passed | |
| `stick_lunge`, `flight_strike`, `chase_tap`, `stick` | | 0 failed |
| `snap_rules`, `press_decides`, `carryon` | | 44, 17 and 4 failed, the same lines as main without either park |
| determinism | | passed |

The four checks that fail in Orb's state fail on c7c4f233a + Orb's state with neither park, line for line. None of them is in CI's Orb's-state set. They're older rows written for main's switches, not something these parks cause.

**QA's spent-hold probe** (Orb's state, seeds 11 to 13, all six arms): 33 holds spent before the third kind, 16 after. The 16 meetings with a rival on the way back are now 0. The 16 left are the probe's "queued" case (an earlier press's exchange starting while the next press is down), so the game itself spends none.
