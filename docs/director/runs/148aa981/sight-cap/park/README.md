# Sight cap: Pile-On counts only landmarks within 6,000 units (Game Design, rulings-2026-12-15.md section 6.1)

Before World's sight fix, the lens counted landmarks the picture can't show: a city 8,000 units out behind a hill, or past the curve. Game Design's ruling is a cap for every reader of the shown list until those readers ask World's sight. A launch's landmark swing doesn't read it (section 6.1). Peaks stay (section 6.2) and coasts come later (section 6.3). The tips and the lens are off on main, so a match on main plays as before.

## What it does

- `DirSwing.inSight(S, M, eyeAlt)` is `WorldLandmarks.inView` with anything farther than `horde.json` `tip.sightD` along the ground dropped. 0 means no cap.
- It is read by four readers:
  - the shown list (`_showSample`);
  - the tips (`_tipAim`);
  - the rest swing's lens (`_lensPicks`);
  - the check's view read (`horde_check`'s `_viewKeys`).
- The launch's landmark swing (`_landmarks`) still reads `inView`.
- The cap lives in the data, beside the shown list's numbers: `tip.sightD` is 6000.

## Game Design's row (T33 in `horde_check`)

An unshown city in the lens 7,000 to 9,500 units out gets no shown mark, no view read, no tip and no rest swing. Each of the three parts is staged where, with the cap off, the same city is marked, tipped at or swung to, which proves the staging.

The staging tries planets in turn until one has such a spot: medium first, then big, then small. On the small planet 8,000 units is most of the way round, so a city that far is seldom in the lens there.

## Section 4.2, judged (Orb's state, tips and lens on, seeds 7, 11, 23, 3, 5, 13, 17, 19)

| Line | Needed | Got |
| :--- | :--- | :--- |
| Rests where some size could show a landmark that end with one in the lens | 4 in 5 (43 of 53) | **53 of 53**: pass |
| Rests with an unshown one in reach that end with one of those in the lens | 4 in 5 (4 of 5) | **4 of 5**: pass |
| Reported: all rests that end with a landmark in the lens | | 53 of 56 |
| Reported: seeds where no size could show one | | none |

## The trial row, re-cut on the cap

`trial-row/` holds the held trial row, rebased onto this park: `rest_lens` and `pile_on_tips`, after `calm_sweep`. They are Orb's next copy's switches.
- `grant-tools-trial-row.patch` (Tools): the two rows in `tools/trial-switches.json`. Their owner text cites sections 4.1, 5 and 6.1 and this folder.
- `grant-netcode.patch` (Netcode): `net/tools/trial.gd` knows both, and lists them as Pile-On only.

These replace `docs/director/runs/4d8ddb22/lens-tips/park/trial-row/`, which no longer applies.

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `sight-cap.patch` | Encounter | `sim/director/swing.gd` (the cap and its readers), `sim/director/tools/horde_check.gd` (T33, the view read and T31's staging through the cap) |
| `grant-horde-data.patch` | `data/fight/horde.json`'s owner | `tip.sightD` 6000 and its note |
| `grant-tools.patch` | Tools | `tools/schemas/fight-horde.schema.json`: `sightD`, optional, 0 to 40,000 |
| `trial-row/grant-tools-trial-row.patch` | Tools | the two trial rows |
| `trial-row/grant-netcode.patch` | Netcode | the trial setup knows them |

They apply on 148aa9816 in that order, with or without hold-clock. World's sight fix (58584b237) is already in the base. The next park (lens-sight) moves the readers to it, and sets `sightD` to 0.

## Results

| Check | Main's data | Orb's state |
| :--- | :--- | :--- |
| `horde_check`, all sections | 374 checks; the only 2 failures were T33's first staging, now fixed (below) | 375 checks, the same |
| T33 with the new staging (a city 7,996 and 8,013 units out on medium planets 3 and 7) | 6 checks, 0 failed | 7 checks, 0 failed |
| T31, T32 (the tips and the rest swing through the cap) | 0 failed | 0 failed |
| the section 4.2 view judge, eight seeds | | pass (above) |
| rollback, Pile-On and the trial setup (2 seeds, 900 ticks, lan and p120) | 120 hash comparisons, 0 failures each | |
| desync, trial setup | 5 runs, 11 checkpoints, 0 failures | |
| `trial-switches --check`; its self-test | 26 rows fit; 17 ok | |
| `orb-state` on a copy | | 32 keys of 29 rows, 0 wrong |
| `validate` | 356 files, 0 errors | |
| the CI data job's node steps (two-fighter ratchet included), on 148aa9816 with this park, the trial row and hold-clock | 37 steps, 0 failed | |
