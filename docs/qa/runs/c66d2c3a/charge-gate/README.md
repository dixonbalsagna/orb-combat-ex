# §3 gate read on c66d2c3ab (17 December)

Rulings `docs/design/rulings-2026-12-13.md` §3 and §8, on the commit with both charging parks (hold-kinds with the returner kind, hold-count with the adopted values, 0 / 30 / 60 and `holdOther.medium` 0.67 / 0.33 / 0). Medium, Orb's state, one on one, 60 matches an arm. Scripted pads only: nobody played or watched a match. Run at below-normal priority, 2 Godot jobs.

## Verdict

| Line | Read | Verdict |
| :--- | :--- | :--- |
| Walking in with B, 35 to 55% | **35.0%** (21 of 60) | **On the floor.** Passes "not under 35" by one match; 20 or fewer would have failed |
| Walking in with the stick, 35 to 55% (the floor holds for the stick too) | **1.7%** (1 of 60) | **Fails the floor, far under.** Was 23.3% before this change |
| Kit player within 5 points of its own read without the change | 31 of 100 with, 32 of 100 without | **Pass** (1 point under) |
| Spacing, room: 90 in 100 reach full | B 93.1%, stick 95.6% | Pass |
| Spacing, arm's length stopped at least twice as often | B 35.1% against 6.1% (5.8x), stick 11.6% against 4.4% (2.6x) | Pass |
| Spent holds by kind at 0 | Returner **0**. Not 0 for the others: 61 of 45,170 holds tried (0.1%, was 1,123 of 48,931): lunge 33, queued press with nothing earlier to account for it 17, flying in at a downed rival 7, other 2, answering his taunt 1 | Returner kind passes; the rest do not, see below |
| §4 signature dropped a let-go blow, over 1 in 50 | 31 of 29,304 (0.1%), all on their way in | Not met; no "let go" or "on the way" fault seen |
| §3 trigger: stick over 55 while B not | No | Not met |
| §3 trigger: over 25% of met-a-flight-strike at the top stage | 11 of 123 (8.9%); the highest arm is close at 19.0% | Not met |

The reader's own "back to Game Design" block says no trigger is met, but it has no check for the 35% floor. By the §8 wording the stick's 1.7% is a miss, so this goes back to Game Design.

## What moved against the joint read (77bd10806, computer-sees only)

| Win rate | Before (77bd10806) | Now (c66d2c3ab) |
| :--- | ---: | ---: |
| Walk-in B | 75.0% | 35.0% |
| Walk-in stick | 23.3% | 1.7% |
| Room B / stick | 30.0% / 20.0% | 13.3% / 21.7% |
| Close B / stick | 26.7% / 18.3% | 1.7% / 5.0% |

- B came down onto the floor exactly. The close B arm (1 win in 60) and the room B arm (8 in 60) are well under it, but the line is for walking in.
- The stick fell the same way, from a start that was already under 35 (23.3%). The stick's stops come mostly from the computer's beams (379 before full, 321 after) and launches, as before, and grabs rose from 76 to 125. The let-go blows that hit fell from 3,752 to 2,775.
- Holds tried on the stick fell from 11,605 to 9,773 and charges begun from 7,263 to 6,428. The count since the player's last touching blow never resets for a player who only charges, so it reaches the higher chances (30, then 60) and stays there. I have not isolated that as the cause; it is what the rule predicts.

## Spent holds by kind (not counted as begun or stopped)

| Arm | Spent of holds tried | By kind |
| :--- | ---: | :--- |
| plain B | 17 of 7860 | lunge 11, queued 5, other 1 |
| plain stick | 12 of 9773 | flying in at a downed rival 7, lunge 5 |
| room B | 14 of 7071 | queued 12, lunge 1, other 1 |
| room stick | 17 of 8323 | lunge 16, answering his taunt 1 |
| close B | 1 of 5700 | lunge 1 |
| close stick | 0 of 6443 | none |

- **Returner meetings: 0** (24 of 25 "challenge" holds in the joint read were these). Down from 1,123 holds spent to 61.
- Exchanges of an earlier press (the press that began the exchange came before this hold, so nothing was spent): 104 + 13 + 233 + 21 + 1 + 1 = 373. They are counted apart and not in the 61.
- Fly-ins 7 and the taunt 1 are the two kinds §7 says must keep the hold; Encounter's probe on seeds 11 to 13 had them at 0, so these are cases that probe did not reach. The 33 lunges and 17 queued presses are the same two cases §7 gave to Encounter ("the 7 queued presses and the 1 lunge"). The lunges sit mostly on plain B (11) and room stick (16); the queued ones on room B (12). Traces of these 61 would need a probe run on those seeds; I have not run one.

## The rest of the read

- **Met a flight strike** (a stick charge spent stopping one): 123 in all, 0.68 a match; plain stick 22, room stick 59, close stick 42. Share of the player's damage 1.5%.
- **Dodged and out of reach** (§6): B 0.8% / 0.9% walking in; stick 0.5% / 2.6%. Blows that went after a rival who left: small (rows in `charge-table.md`).
- **Lost with no cue from the sim:** 195 stick charges of 19,724 begun (1.0%; room stick 151, 2.1%), none on B. This is the sim's state alone; charge-causes names them.
- **Kit player** (`kit-table.md`): wins 31 of 100 against 32 (95% interval 22.8 to 40.6 and 23.7 to 41.7); planned exchanges a minute the player starts 3.60 against 3.61, the computer starts 0.72 against 0.72; match length median 286 against 287 s; computer grab tries a minute 0.27 against 0.30; heavies released 74.1% against 73.8%; heavies interrupted 4.4% against 4.9%. No change worth naming.
- **Light-first pad:** not part of this read (Encounter's, 50% on their seeds).

## How it was run

- **Tree:** `c66d2c3ab` archived and put in Orb's state with `tools/orb-state.mjs` (29 keys; read back "0 not on"); the one-on-one switch is committed in `orbs_player.gd`.
- **"Without this change" tree:** the same tree with `data/director/ai.json` changed to the values before the hold-count park: `grabCharge.holdOther.medium` `[1, 0, 0]` and `grabCharge.holdCount.medium` `"window"`. Only that file differs.
- **Charge players:** `node qa/charge-read.js run --root=<tree> --out=<dir> --procs=2 --levels=medium --matches=60`, 6 arms, 360 matches, tables by `node qa/charge-read.js table <dir>` (`charge-table.md`, one line a match in `charge-matches.txt`).
- **Kit player:** `qa/godot/orbs_player.gd --solo --combat --mode=kit --level=medium`, seeds 1 to 100 on each tree, by `scripts/kit-run.js`; table by `node qa/combat-base.js F=<dir> N=<dir>`.
- **Reader files** are as committed (02216d3a9); nothing of mine changed after the read began.
- No match was timed or read while the machine was saturated by my own runs; the read ran from about 05:45 to 08:22 with the charge arms finishing at 07:36.

## What goes back to Game Design

1. **The stick walking in is at 1.7%, against a floor of 35.** B is on its floor (35.0%); the stick is not. §8's last part names arm B (0, 15, 30 with 0.67 / 0.33 / 0) for exactly a landing under 35, run straight away; this read is under 35 for the stick, not B, so it is GD's call whether the stick's count should be eased on its own (the count is shared by hand's holds, so a stick-only fix is a data change to be named).
2. **Spent holds: 61 are left** (fly-in 7, taunt 1, lunge 33, queued 17, other 2). Encounter's probe had these kinds at 0, so the kinds exist beyond their seeds.
