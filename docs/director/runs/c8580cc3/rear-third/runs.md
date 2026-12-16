# The rear third: the build's runs, 2026-12-15

Encounter. Game Design's [rulings of 13 December, section 5](../../../../design/rulings-2026-12-13.md), step 2, built behind its own switch ([pending/rear-third](../../../pending/rear-third/)). The count before it: [runs/77bd1080/rear-count](../../77bd1080/rear-count/runs.md). Every run was headless, at below-normal priority, one Godot run at a time, through `tools/godot-run.sh` with a fresh data folder each time.

## The copies

- **Main's data:** f87bd6e5e with the lunge park, which is the same code as main c8580cc31 (that commit adds only docs), and the five patches.
- **Orb's state:** the same, then `node tools/orb-state.mjs <tree>`: 29 keys of 26 rows, none wrong, `rear_third` on.

## The read (Orb's state)

Medium, QA's mixed pad, 8 seeds (1001 to 1008), whole Pile-On runs, alone and with two. The probe is the count's, with the gap's holds added: [pile_rear2.gd.txt](pile_rear2.gd.txt), summed by [rear_sum2.py.txt](rear_sum2.py.txt). The switch-off figures are the count's own runs (the same seeds, the same pad).

Per minute of run time: the median of the runs, with their range in brackets.

| | Alone, off | Alone, on | Two, off: P1 / P2 | Two, on: P1 / P2 |
| :--- | ---: | ---: | ---: | ---: |
| Pack swings | 63.2 | 62.0 (61.8 to 62.3) | 45.2 / 44.9 | 43.3 / 41.7 |
| Warned | 22.2 | **4.9 (4.7 to 5.2)** | 14.5 / 13.8 | **4.2 (3.3 to 4.6) / 3.9 (3.5 to 4.3)** |
| Swings that waited | 0 | 719 of 3,526 (20%) | 0 | 246 of 2,147 (11%) / 265 of 2,062 (13%) |
| Held back, body-seconds a minute | 0 | 1.7 | 0 | 1.2 / 1.3 |
| Body lost | 38% (37 to 40) | **35% (32 to 37)** | 17% / 17% | **16% / 15%** |
| Wave 8, mean | 61.9 s | **61.2 s** | 50.8 s | 50.5 s |
| Wave 8, median; runs at 60 s or more | 63.6 s; 5 of 8 | 60.0 s; 4 of 8 | 50.9 s; 0 of 8 | 50.5 s; 0 of 8 |
| A run | 7.26 min | 7.13 min | 6.24 min | 6.24 min |
| Warned sooner than 30 ticks before its blow | | 0 | | 0 / 0 |
| Two warned at one player closer than the gap | | 0 | | 0 / 0 |

All 32 runs reached wave 8.

- **A swing that waited** is one by a body that the gap held back at least once since its own last swing. A "held" tick is one where a body is free to swing, has a lane, is in its player's rear third, and the gap isn't over.
- **Swings that waited still happen.** Overall swings went from 63.2 to 62.0 alone (2% fewer) and 4 to 7% fewer with two.

## The checks

| Run | Copy | Result |
| :--- | :--- | :--- |
| `horde_check` | Main's data | 336 checks, 0 failed |
| `horde_check --trial` | Orb's state | 337, 1 failed: T28's run with two, then fixed (below) |
| `horde_check --only=t28 --trial`, after the fix | Orb's state | 31 checks, 0 failed |
| `horde_check --only=t28`, after the fix | Main's data | 30 checks, 0 failed |
| `horde_sound_check` | Orb's state | The same 7 known rows as main's Orb's state, word for word (129 pass in both) |
| `effects_check` | Orb's state | 35 failed and 521 script errors (in `brawl.gd`, `zip.gd`, `ground_field.gd` and the check's other-fights section). The same copy with the switch off gives the same 35 rows and the same errors, word for word, so it isn't this change |
| `horde_draw_check`, `coop_check`, `target_frame_check`, `pile_calm_check`, `anim_check --set=push`, `hud_check` | Orb's state | 0 failed each |
| `haptics_test`, `bark_check` | Main's data | 0 failed each |
| `parity` | Main's data | Golden check passed |
| `determinism` | Main's data, then Orb's state | Passed both times |
| `replay_xproc_check` | Main's data | Hard 73ea32118c5d533a, Easy 95bcdab8c4e55050, Medium ea377f00d52091ca: main's hashes |
| `fights_check --ci` | Main's data | 0 failed |
| `rollback_check`, `--setup=trial` and `--setup=pileon` | Main's data | 120 hash comparisons each, 0 failures |
| `desync_check --setup=trial` | Main's data | 11 checkpoints, 0 failures |
| `trial-switches.mjs --check`, `validate.js` | | 23 rows; the schema takes the block and refuses a 120° angle |

**T28's failure with two in Orb's state** was the check's, not the rule's. Orb's state has the sent body flying on in a flight slot (GB-019), so a body that winds up and is sent flying on the same tick has that tick's events under its flight slot. The check read its wind-up as coming from a body that wasn't free. The fix maps it back through the carry's cue, and it doesn't read a blow time from a swing spoiled that same tick. On main's data there is no carry, so main's rows don't change.

## Faults (main's data, T28 only)

Each fault was put into the rule and T28 run on it. Every one fails:

| Fault | Rows failed |
| :--- | ---: |
| No gap: the mark's gap is never set | 11 |
| Every wind-up past the back still warned | 7 |
| A rear-third wind-up keeps today's 20 ticks | 5 |
| No distance limit | 1 |
| No cone: above and below count as behind | 2 |
