# The wide beam, an aura and blasts in one picture

Performance and Platform, 2026-12-02, for the EP, in the quiet window. The first reading with a wide beam, an aura and blasts on screen together. Web builds of 7ac72811, built-in graphics, 1280x720, High, Reduce flashing on.

- **main:** 7ac72811 as it stands (wide beams on).
- **parks:** main + VFX's `beam-width-cost`, then `carryon-look`, then `beam-width-cost2/apply-after-carryon.patch`.
- **base:** the old beam width and no aura (a scratch stand-in for the old look).

## Answer

**With the parks, the flight frame is over the budget as soon as one aura is up: +1.25 ms against 1.0.** Without the aura it is +0.62. The struggle frame is inside (+0.31).

ms added over **base**, mean of two rounds (medians in brackets):

| Arm | Flight | Struggle |
| :-- | --: | --: |
| main, with the aura | +4.29 (+4.25) | +0.81 (+0.85) |
| **parks, with the aura** | **+1.25 (+1.25)** | +0.31 (+0.35) |
| parks, no aura | +0.62 (+0.65) | +0.28 (+0.30) |
| base, the whole frame | 18.27 ms | 10.47 ms |

- **The budget** (Look Profile spec, section 6): at most 1.0 ms added at the middle and 1.5 at the slow end, "with both auras, two beams in a clash and four blasts on screen".
- **The aura is about 0.6 ms of the flight frame** (1.25 minus 0.62). The parks need about 0.25 ms more from somewhere.
- **The struggle frame does not price the aura.** The camera is pulled far out, the fighters are a few pixels tall, and the aura covers almost nothing there (+0.03). Read the flight frame for it.
- **The slow end:** struggle +0.30, inside 1.5. Flight not readable (the base arm's 95th is the sync-off pairing, 32 ms).
- **Two candidate cuts** are under "Where the aura's 0.6 ms goes" below. Both were timed later that night, on top of VFX's `aura-reach` (next section).

## Aura-reach and the two cuts (window 5, build 40d6d7ef)

**VFX's `aura-reach` alone saves 0.13 ms, not the 0.25 needed.** The same picture to the pixel, and the flight frame is still over: +1.11 against 1.0.

Flight frame only, High, built-in graphics. Parks as above plus, per arm, VFX's `docs/vfx/pending/aura-reach/apply.patch` (it stops the spark search at cells a spark can reach). ms added over base:

| Arm | Added, average | Added, median | Against 1.0 (average) | Saved on parks | Pixels against parks |
| :-- | --: | --: | :-- | --: | :-- |
| parks, no aura | +0.61 | +0.8 | inside | | |
| parks, with the aura | +1.25 | +1.4 | **OVER by 0.25** | | |
| + aura-reach | +1.11 | +1.3 | **OVER by 0.11** | 0.13 | none |
| + reach + no shake at High | +0.97 | +1.2 | under by 0.03 | 0.28 | 435 differ around the body: 74 past 12 levels, 2 past 40 |
| + reach + box 60 | +0.97 | +1.2 | under by 0.03 | 0.28 | none in this frame |

- **By round,** aura-reach saved 0.12, 0.15 and 0.14. On top of it, no shake saved 0.16, 0.15 and 0.13, and box 60 saved 0.16, 0.14 and 0.13.
- **Parks repeated window 4:** +1.25 both times, on a different build.
- **The margin is thin.** Either cut on top of reach gets 0.03 under on the average. By the median, every arm with the aura is over.
- **All three together** (reach, no shake, box 60) was not measured. The two cuts overlap (a smaller box has fewer pixels to shake), so their savings should not be added up.
- **Box 60 is not look-cleared.** The pixels match in one frozen frame. VFX asks for a pair in motion and over a light wall first.
- **18 of 18 runs valid:** load 8% at most, no Godot process, no other capture browser. Rounds agree to 0.04 ms. The five scratch trees froze the same sim state (headless gameplay hash).
- "No shake" is `high.jitter` false in `data/look/energy-quality.json`; "box 60" is `REACH` 80 to 60 in `render/vfx/look/energy_view.gd` (for every look, as built here). Both are scratch edits, made by `tools/beam-width/prepare2.mjs` (variants `reach`, `reachnj`, `reachbox`).
- Records: `runs/40d6d7ef/aura-reach/`.

## Aura-near, and the latest code (window 6, 2026-12-03)

**VFX's `aura-near` reads the same as the box-60 arm: +0.96 ms against 1.0, to the pixel the same picture.** On the latest code (dc7f4253) the aura adds only 0.31 ms, but **the beam fixes are not in it, so the flight frame there is +4.12 ms.**

Flight frame, High, built-in graphics, three rounds, with the beam trial on. Added over base:

| Arm | Build | Added, average | Added, median | Against 1.0 (average) |
| :-- | :-- | --: | --: | :-- |
| reach + box 60 (window 5's arm) | 40d6d7ef + parks | +0.94 | +1.1 | under by 0.06 |
| **reach + `aura-near`** | 40d6d7ef + parks | **+0.96** | +1.1 | under by 0.04 |
| latest code, no aura | dc7f4253 | +3.82 | +4.0 | **OVER** |
| latest code, with the aura | dc7f4253 | +4.12 | +4.3 | **OVER by 3.12** |

- **`aura-near` against box 60:** 0 pixels differ (rounds 1 and 2); averages 0.015 apart.
- **Box 60 repeated:** +0.97 in window 5, +0.94 now. By the median every arm is still over.
- **The aura on the latest code:** +0.31 average, +0.30 median (with against without, same build). `aura-reach` and `aura-near` are in it.
- **Why the latest code reads high:** VFX's `beam-width-cost` still applies to it cleanly, so it has not landed, and neither have the carry-on and second cost patches built on it (their new settings and functions are not in the code). +3.82 without an aura matches the first reading of the wide beams (+3.8, `beam-width-2026-12-01.md`). With those parks the same frame without an aura read +0.61 (window 5).
- The latest code's picture differs from the parks build's (24% of pixels past 2 levels of 255, 2.5% past 12): other work has landed since, and the parks are not in it. Not looked into.
- 15 of 15 runs valid: load 19% at most, no Godot process, no other capture browser. Rounds agree to 0.05 ms.
- Records: `runs/dc7f4253/aura-head/`.

## Where the aura's 0.6 ms goes (flight frame)

From the two saved frames (with and without the look), VFX's shader (`render/vfx/look/`), the look's data and earlier readings. **Nothing new was timed, and the 0.6 ms cannot be split from a picture.**

**What the picture gets for it.** The look changes about 2,000 pixels, 0.2% of the picture, none further than about 35 pixels from the body (past 2 levels of 255; one moment). Without the look the game's standing aura is drawn there (a faint wavy ring), so the 0.6 is the new look **less** the old aura. The right half of the aura lies under the beam.

**What the shader does for it.** It runs on a rectangle reaching 80 world units out from the body, about 50,000 pixels here (estimated from the code). Every pixel works out the distance to the body's ten capsules. Every pixel within the 80 then searches for sparks, and at High searches a second time for the trail. The soft shell layer is skipped beyond about 25 units, so it is not the bulk.

**Rough shares, from other readings in another scene** (the clash, not this frame; they do not add exactly):

| Part | About | From |
| :-- | --: | :-- |
| The shake (`jitter`): it makes the spark search 9 grid cells instead of 4 at fight size | 0.24 ms | `aura-medium-2026-12-02.md`, at Medium |
| The trail and the fourth noise detail (High only) | 0.1 ms | High against Medium, `look-cost-reread-2026-11-30.md` |
| The rest: the distance field, the narrow search, the shell | 0.3 ms | the remainder |

**Two cuts that should keep the look** (VFX's code and data; the look is theirs and Orb's to judge):

1. **No shake at High**, as `aura-medium` does at Medium: `high.jitter` false in `data/look/energy-quality.json` (and the same default in `look_profile.gd`). VFX's gate at Medium found before and after the same. **Expect about 0.2 ms.** Not timed or look-gated at High. It touches every look, though only the sparks showed a saving.
2. **A shorter reach for this look: about 60 world units instead of 80.** By the shader's arithmetic the sparks change a pixel by at most about 4 levels of 255 beyond 60, but up to about 17 at 40, so no shorter than 60. About a third fewer pixels do the work. **Expect 0.1 to 0.2 ms.** It has to be per look (the cloud and rain looks reach further) and grow with the tier and a struggle's swelling.

- **Together, perhaps 0.35 ms,** which would take the flight frame from +1.25 to about +0.9, under the 1.0. That is an estimate with little room, not a result.
- **Not offered:** dropping the trail at High (about 0.1 ms, and it changes the look).

## What is in the picture, and what is not

- **One aura, not two.** Only the Protagonist has an aura look in L3 (`blue_jump_sparks` here). A second would add more, untimed.
- **Blasts:** four in flight in the sim in every arm, drawn as they are drawn today. So they cost the same in every arm and are not part of the "added" figures. **Not all four are in view:** the saved flight frame shows one.
- The struggle frame is two beams in a clash; the flight frame is one beam.
- Not read: 1080p, Medium or Low, the other three looks, a second PC, the Windows program.

## How it was read

- A frozen frame drawn 360 times with sync off. The arms were checked headless to freeze the same sim state (same gameplay hash).
- **16 of 16 runs valid:** load 6% at most, no Godot process, no other capture browser. The two rounds agree to 0.02 ms.
- Records: `runs/7ac72811/beam-combined/`; table: `runs/7ac72811/beam-table.txt`. Saved frames show the fighters and stay in scratch.
- Tools: `tools/beam-width/` (`--shots 4 --look blue_jump_sparks`).
