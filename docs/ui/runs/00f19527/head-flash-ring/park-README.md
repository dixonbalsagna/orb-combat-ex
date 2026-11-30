# head-flash-ring (UI & UX, 2026-11-30): head flashes no longer wait for a ring that is never drawn

Parked, not landed. Changes what is on screen: look gate and flash checks below. Independent of the other parks (cut on main at f1f884fb plus `a11y-dead-settings`). No grant, no new words.

`head-flash-ring.patch` (sha1 0f396d19ee95, 3 files: `ui/hud/ui_hud.gd`, `ui/tools/hud_check.gd`, `docs/ui/hud-spec.md`).

## The fault and the fix

Rendering asks `UiHud.crown_up` before showing a head flash, and holds back, drops or cuts the flash while a damage ring is up. Under `minimal_hud` the ring is never drawn, but `crown_up` still said it was up. It now says no when no ring is drawn (`minimal_hud` on, or `show_crown` off).

## How much it changes (headless match log, normal mode)

Head flash starts logged tick by tick, before and after, same matches:

| Match (18,000 ticks, 5 minutes) | Ring pops | Difference |
| :--- | ---: | :--- |
| seed 104 | 8 | none |
| seed 4 | 9 | two "hurt" flashes that were lost now show: tick 12628 (player two), 17748 (player one) |
| seed 100, against the dummy | 16 | one "hurt" starts at tick 14214, on the wounding blow, instead of 14315 |

In `collapse` and in the first 3,600 ticks of seeds 104 and 100 (the lengths of the cause table's three worst clips) **the ring never pops**, so the change cannot alter a frame of them.

## Look gate

`docs/ui/img/run/head-flash/hurt-seed4-tick12638-before-after.png` (git-ignored: it shows in-progress fighter art). BEFORE | AFTER, web build, seed 4, Reduce flashing on (the default), tick 12638: the blow that reads "Arms: bruised". After, three small "hurt" marks sit over Loupe's head; before, none. The two clips differ in 15 frames (ticks 12635 to 12649), by 42 to 117 pixels of 518,400.

## Flash checks

**Headless count (the flash register's whole log, normal and Reduce flashing), before and after.** `collapse`, seed 104 and seed 100 against the dummy (the three worst clips' matches at their clip length): identical reports. Where the change acts, the register's per-second readings are the same before and after and every run is "ok": seed 4 for 18,000 ticks (normal 2.42 of 2.5, Reduce flashing 1.00 of 1), seed 100 against the dummy for 15,000 (2.39, 1.00). In seed 4 the extra head flashes take a little of the shared budget: head flashes granted 32 then 36, body hit flashes 551 then 548. This is the count half only; it measures no pixels, and `tools/flash/flash_worst.gd`'s headless run is known to drift from the web capture.

`runs/`: `flash-count-before.txt` and `-after.txt`, the tick-by-tick `head-flash-log-*` with the probe that made them, `hud-check-full.txt` (8782 checks, 0 failed, with `text-size-check` applied too), `gates.txt`.

**Pixel windows (run on a quiet PC, `runs/pixel-readings.txt`).** Seed 4, 180 frames around ticks 12628 and 17748, both modes, before and after, on f1f884fb web builds: **all eight PASS** (0 general, 0 red, 0 area, 0 dips).

What changes on screen in those windows:

| Window | Reduce flashing on (the default) | Normal |
| :--- | :--- | :--- |
| around 12628 | 16 frames: the three "hurt" marks only | 44 frames |
| around 17748 | 14 frames: the three "hurt" marks only | 45 frames |

**In normal mode more than the marks changes.** The restored head flash takes its share of the one flash budget, so for about a second after it other flash effects fall on different ticks: white body washes on a fighter (some no longer shown, others now shown) and a faint ring (12655-12671, 12696-12708, 17786-17802, 17812-17820). This is the budget working as it does for any granted flash; the head flash register's counts above stay inside their limits. It is on the fighters, so it is Rendering's and VFX's picture as much as UI's.

Crops, before | after (git-ignored, in-progress fighter art): `docs/ui/img/run/head-flash/normal-marks-and-wash-seed4-before-after.png` (12638, 12655, 17786) and `normal-later-seed4-before-after.png` (12671, 12696, 12706, 17795, 17820).

For the cause table's clips and `collapse` the change cannot alter a frame (no ring pop in their length).
