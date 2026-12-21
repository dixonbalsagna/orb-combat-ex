# CI fix: hud_check in Orb's state (8 rows, all check-side)

On main 932f5d3d7 `hud_check` in Orb's full state failed 8 rows (9,334 checks, 8 failed). In each the game is right and the check's expectation was written for the plain state. One file: `ui/tools/hud_check.gd`.

| Rows | Cause in Orb's state | Check change |
|---|---|---|
| pile-on teaching (Controls page) | the beams switch is on, so `UiData.refused` no longer refuses the Beam line: the page loses only Action | expect 1 lost line with beams on, 2 otherwise |
| pile-on teaching (its page, forms off) | the page's new Beam line (icon `rh_beam`, needs `beams`) is drawn only with `right_hand` and `legend_beam` on, which the check pins off: 10 written, 9 shown | the rule turns both on and restores them |
| carry: a nine-slot match | the juggle adds four slots: 13 fighters | accept 9 or 13, and models equal fighters |
| lan: A on Play over a network | `aura_pick` is on, so the screen is Host, Join, Your aura, Back (the aura step, not Online) | the lan rule pins `aura_pick` off and restores it |
| real start (4 rows): the result line | `hostWaves` is on, so the run plays 6 waves and the line says "six"; the check expected the data list's 8 | expect the run's own count (`S.horde.count`), else the data's list |

**Checked** on scratch trees of 932f5d3d7: Orb's state (`orb-state.mjs`) before 9,334 checks, 8 failed; after 9,334 checks, 0 failed. Plain state after: 9,334 checks, 0 failed. The patch is LF and applies to main.
