# Parked: the rear warning's own pulse (`warn_behind`)

Controls. First parked 2026-12-13 (`docs/design/rulings-2026-12-13.md` section 5: blows from behind are rare, and every one is warned). **Re-cut 2026-12-15 on the EP's go, now that Encounter's rear rule is on main** (5d9e362a6, `play.rear`, off).

**Status: ready to land, both patches.** They apply on b8cb321a1.

## The parts

| Patch | What | sha1 | sha256 |
| :--- | :--- | :--- | :--- |
| `warn-behind-kind.patch` (first) | `sim/input/haptics.gd` (the kind), `sim/input/test/warn_behind_test.gd` (+ `.uid`), `sim/input/test/haptics_test.gd` (the kind list is 34), `docs/controls/haptics.md` | 5197112d4770aef07d91e4c1749d445f5f783211 | ff34e62f6c1beaf2d6063013ee4a0204b18c2cafc3ac583911c7619f42136c4a |
| `warn-behind-wire.patch` (second) | `haptics.gd` (`horde_wind` `behind` asks for the kind while the rear rule is on), `horde_refusals_test.gd`, `warn_behind_test.gd` (a real-match row), the doc | c32d8fdac0d4a235336883450c58d42307579c3f | 09ebdf55e42d97af64119986aeb80c22011576800b5b11db3a0b029701e06497 |

`git -c core.autocrlf=false apply`, 0 CR. No schema, data or host change.

## What changed in the re-cut

- **The pulse now asks the rear rule.** With `play.rear` off the director still sends `behind` for every blow past the back (about 25 a minute), so the old wiring would have pushed all of those through other pulses. Now: rule on, `warn_behind`; rule off (main today), today's `incoming_low`, unchanged. The same test Audio uses (`DirHorde.rearOn()`).
- **The second knock is at 130 ms, not 90**, where Audio's is.
- It rides the warning cue (`horde_wind`, at the start of the wind-up), never the blow's arrival, so Game Design's second call (an unwarned blow from the rear third misses) does not move it.

## The pulse

The low thud that plays today (`incoming_low`: 0.1 / 0.55, 30 ms) twice, at 0 and 130 ms (a phone 18 ms twice). It plays through the pad's 80 ms gap and does not take the pad's clock, so it is never dropped and never shuts out the hit after it; its own gap is 200 ms. A pad plays one effect at a time: it cuts short what is playing, and a hit between the two knocks can have its tail cut by the second.

## Against Audio's warning

Real two-seat Pile-On, three minutes, the same events fed to both (`sync.txt`): rule on, 9 pad warnings and 9 sounds, **all 9 on the same tick and seat**, neither alone. Rule off, neither (and the 21 old thuds). Both knocks are at 0 and 130 ms in each. Not measured: the delay of a real pad or speaker after it is asked. If Orb picks Audio's other option (`layers`, one swell), only the first knock has a partner.

## Tests (records: `docs/controls/runs/04f1a20b/warn-behind-recut/`)

| Run | Result |
| :--- | :--- |
| All 53 input scripts, main's data | 4,752 checks, 0 failed, no SCRIPT ERROR |
| All 53, Orb's state with `play.rear` on | 4,752 checks, 0 failed, no SCRIPT ERROR |
| After the move to 130 ms, both states: `warn_behind_test` / `haptics_test` / `horde_refusals_test` | 59 / 97 / 44, 0 failed |
| Real match, rule on (in `warn_behind_test`) | warned from behind 4 and 5 a seat in three minutes; every one asked and played |

The two full runs were made with the 90 ms knock. After the move, the three scripts above were run again in both states, and `full_send_haptic_test` (14), `impact_haptics_test` (58) and `take_back_claw_test` (55), which scan the kinds or the cue, on main's data: all 0 failed. Nobody has held a pad with it.
