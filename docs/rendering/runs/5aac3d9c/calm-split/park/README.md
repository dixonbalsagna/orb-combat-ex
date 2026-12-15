# calm-split: a calmer hillside while the split screen is open (Rendering, 2026-12-13)

**Two players who fly apart now pass the flash reading on main's own camera.** While the split is open, and only with Reduce flashing on, the ground's lit and shaded faces are drawn closer together. Parked switched off: it changes the default look, so it needs a yes on a picture. One line turns it on.

`calm-split.patch` applies on `40c31e218`. Rendering's files only: `render/core/`, `terrain.gdshaderinc` and `flash_reg_check.gd`.

## What it does

Two players who part sweep each half of the screen over a hillside at 1 to 2 screen widths a second. In the second that fails, the hillside's lit, middle and shaded faces trading places are about 60% of all the changes, and hillside against sky another 23%. Houses are about 10%.

The ground already had a setting that holds those faces within 0.08 of each other in brightness, around the land's own tone (`CALM_STEP`, knob A of `contrast-plan.md`). Kept on all the time, it was turned down, because it flattens the rock for good. Here it's on only while the split is open, and comes and goes with the dividing line. In one view the ground is drawn as ever, and nothing is blurred or faded.

**Turn it on:** `calm-split-on.patch`, on top, one line (`CALM_SPLIT_ON` in `render/core/look.gd`). On a local build, `?calmsplit=1` or `--calmsplit`, and `nocalmsplit` for the other way.

## The readings

Main's camera, Reduce flashing on. Each cell is full scale / half scale, with the two stricter tests in brackets. Our gate is 2.5, and 3 on a stricter test.

| Clip | Main | With it on |
| :--- | :--- | :--- |
| `pileon-apart-night-2p`, 960 by 540 | 4 (4.5, 3) / 4 (4.5, 3) | **1.5 (2, 2) / 2 (3, 2)** |
| ... 1024 by 768 | 3 (3.5, 3) / 3 (3.5, 3) | **1.5 (2, 1.5) / 2 (3, 1.5)** |
| The same at noon, 960 by 540 | 3 (3, 3) / 3 (3, 3) | **1.5 (2, 2) / 2.5 (2.5, 1.5)** |
| ... 1024 by 768 | 3 (3, 3) / 3 (3, 3) | **2 (2, 2) / 2 (2.5, 2)** |
| `pileon-scatter-night-2p`, 960 by 540 | 1.5 (1.5, 1.5) / 2.5 (2.5, 1.5) | **2 (2, 1.5) / 2.5 (2.5, 1)** |
| ... 1024 by 768 | 1.5 (1.5, 1.5) / 2.5 (2.5, 1.5) | **2 (2, 1) / 2.5 (2.5, 1)** |

Messy reads slightly worse at full scale, 1.5 to 2, and still passes: with its faces closer together, a slope is more of one tone, so a little more of it crosses the line against the sky.

With the switch off, all 1,500 frames of the first clip are main's own, file for file.

## What it costs the eye

In the two halves the hillside is a little flatter: its dark face is lifted and its pale face lowered, by at most 0.1 in brightness. Its shapes still read, and the figures stand out slightly better on the dark side. Sky, houses, trees, fighters and effects are untouched. A fair trade, not a gain.

Pictures, main on the left, in `docs/rendering/img/calm-split/` (git-ignored): stills at night and at noon, and a loop of one flight.

## What was tried first

**Easing it in by how fast a half moves** was the first build. It passed at 960 by 540, but not on a stricter test at 1024 by 768. The ground's tone drifted back while the players were fighting, and that drift tipped pixels over the line by itself. Four easings read anywhere from 1.5 to 3. Following the split has no timer and no speed in it.

## Checked

| | |
| :--- | :--- |
| Fifteen render checks on main's data, `40c31e218` with the patch, switch off | all pass: `flash_reg`, `pane`, `tile`, `drawn` (with `--tiles`), `ground`, `ground_link`, `horde_draw`, `fore_line`, `dev_keys`, `drawn_place`, `outline`, `flash`, `shadow_share` and `hud_words` checks, and `determinism` |
| `flash_reg_check` in Orb's full state | passes. It failed three older rows there before: its matches named no mode, so they were Pile-Ons. They're named now |
| Its two new rows | none in one view, as far as the split is while it opens, whole once open; none with Reduce flashing off or the switch off |

## Limits

- Read on planet 7's first town, two fights, main's camera. Camera's re-cut of `calm-panes` moves the halves differently and has to be read with it.
- It holds the plain ground. Boulders, snow, craters and houses keep their own steps.
- The one-player fast flight (GB-025) is a single view, so this doesn't touch it.
