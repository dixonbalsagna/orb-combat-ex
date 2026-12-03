# The 10 fighter-matches winded over 15% (switches on), by role (QA, 2026-12-03; from the W4 read's records, no runs)

For Game Design's recast row (`docs/design/rulings-2026-12-03.md`): no chaser winded over 15%; fleers reported.

**All 10 are fleers.** Each is the Protagonist, who in that match opened the gap 2.9 to 36 times as long as the Rival did, turned his back 3 to 20 times against the Rival's 0 to 4, and was winded while the Rival never was. No chaser among them. All the times he became winded were off the brink.

| Level, seed, seating | Winded share | Times | Opening the gap, s: him / Rival | Turned back: him / Rival |
| :--- | ---: | ---: | ---: | ---: |
| Easy 1011 default | 17.3% | 2 | 51 / 3 | 14 / 0 |
| Easy 1006 swap | 20.3% | 1 | 48 / 11 | 20 / 1 |
| Easy 1012 swap | 15.3% | 2 | 55 / 2 | 16 / 0 |
| Easy 2001 default | 17.6% | 1 | 32 / 2 | 12 / 0 |
| Easy 3011 default | 15.4% | 1 | 38 / 4 | 13 / 0 |
| Easy 4008 default | 22.7% | 1 | 56 / 20 | 18 / 4 |
| Easy 4009 default | 32.4% | 1 | 25 / 8 | 3 / 0 |
| Medium 2002 default | 28.8% | 1 | 32 / 6 | 7 / 0 |
| Medium 2003 default | 16.5% | 2 | 43 / 10 | 12 / 0 |
| Medium 2006 default | 24.0% | 2 | 54 / 3 | 15 / 0 |

**What the records can't say.** They hold who opened the gap over the whole match, not what each fighter was doing during the winded time. A winded spell lasts until the wind rests back, and it can be long (Easy 4009: one spell, 175 s of winded ticks; Medium 2002: one, 149 s), so part of that time may not be fleeing.

**One match re-run with a finer count (2026-12-03, Easy 4009, `wave_read.gd` now records `windedBy`).** Of his 10,477 winded ticks he was opening the gap in 290 (3%), the Rival was in 4, and in 10,183 (97%) neither was. So he became winded as a fleer and then stayed winded for nearly three minutes of ordinary fighting. The other nine matches were not re-run.
