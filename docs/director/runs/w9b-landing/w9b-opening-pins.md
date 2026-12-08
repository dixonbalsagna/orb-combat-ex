# Parked: window 9b's old-opening pins for chase_tap_check, beam_trial_check and grab_charge_check (check-only, golden-neutral)

Encounter, 2026-12-07, on the EP's brief for window 9b (`docs/sim/runs/fdc0ed4dc/window9b/README.md`).

## Why

World's opening band (`data/biomes/planet.json` touchClear 2400, touchReach 3100; window 9b items 3 and 4) moves where the fight starts, on the default world and on every planet. Some rows of three director checks stand at fixed places, so on the 9b tree they fail for that reason alone:
- `chase_tap_check`: 3 rows
- `beam_trial_check --ci`: 4 rows
- `grab_charge_check --ci`: 11 rows

The rows are listed under "The results" below.

## The change

Each check's `_init` now calls `WorldPin.oldOpening()` first, with a comment saying why.
- `WorldPin.oldOpening()` is the tests-only helper in `sim/world/tools/pin.gd`, on main since window 8. It sets touchClear to 0, which also turns the touchReach band off, and forgets the planets made so far.
- This is the old opening that parity's rows and window 8's probe pins (`w8-probe-pins`, `full-send-pin`) run on. Those parks carried a local copy of the two lines; this park calls the shared helper, as World's own pins in the opening-band park do.
- It affects this process only. No rule, data or shipped code changes.

| Patch | Owner | What | sha1 | sha256 | Lines |
| :--- | :--- | :--- | :--- | :--- | ---: |
| `w9b-opening-pins.patch` | Encounter | `sim/director/tools/chase_tap_check.gd`, `beam_trial_check.gd`, `grab_charge_check.gd`: one call and three comment lines at the head of each `_init` | 03a2bad1a6a6f8155e3d106e7f3ed933c6ef5bc8 | bb6bc1a4e6beb398e2330352ca66c7eca1eed11a121050b88679b23b328b04ed | 12 added, 0 removed |

**Landing.** Apply it after window 9b's item 14 (`w9b-core-pins`) with `git -c core.autocrlf=false apply`. None of items 1 to 14 touches these three files, so it also applies on main f27e3e6eb alone and gives the same bytes there. It has 0 CRLF.

## The results

**The trees.**
- **Window tree:** main f27e3e6eb plus window 9b's parks 1 to 14 in the README's order, each with `git -c core.autocrlf=false apply`, and `golden-target.json` (0db715f4) in place.
- **Control:** the window tree without the pins.
- **Pinned:** the window tree with this patch.

**How they ran.** Every run went through `tools/godot-run.sh` headless, below normal, with a fresh `ORB_RUN_DATA`, at most three Godot jobs at once. Each verdict was checked by `gate.mjs`, and no run had a SCRIPT ERROR line.

| Check | Control (the band, no pin) | Pinned |
| :--- | :--- | :--- |
| `chase_tap_check` | exit 1, **3 failed** | **exit 0, 0 failed** |
| `beam_trial_check --ci` | exit 1, **4 failed** | **exit 0, 0 failed** |
| `grab_charge_check --ci` | exit 1, **11 failed** | **exit 0, 0 failed** |

**The control's failing rows:**
- **chase_tap**
  - he comes down first: the blow waits, and lands as he gets up
  - an ordinary blow: his guard takes it
  - a short send is held up to minAirTicks, and he lands where he would
- **beam_trial**
  - a fighter who never enters the beam takes nothing
  - two beams aimed within 15 degrees always start a struggle (every gap and angle: none)
  - N1, VFX's contract on the meeting tick
  - the fire-back rule from 1,500, 3,000 and 4,000
- **grab_charge**
  - G1 in the close band
  - moments 1, 3 and 4
  - G3, the clinch's end
  - moment 2
  - moment 5, the reversal
  - moment 6, the tech
  - moment 7, a stray
  - moment 9 with G5, the lockout
  - the reacted heavy from 2 bh
  - R7
  - C5

Every one is a scripted stage at a fixed place that the band moved.

**Broken rows still fail.** None of the three checks has a negative control of its own. So on a copy of the pinned tree, each check ran once with one rule value changed in `data/director/interrupts.json`, and the file was put back after each run:

| Check | Value changed | Result |
| :--- | :--- | :--- |
| `chase_tap_check` | `chase.tap.priceStep` 1.5 → 2.0 | **exit 1, 1 failed**: only "free, 20, 30, 45: the price rises 1.5 times each" (it read 0, 20, 40, out) |
| `beam_trial_check --ci` | `beamPlays.space.enabled` false → true | **exit 1, 1 failed**: only "the switch is off on main" |
| `grab_charge_check --ci` | `grabCharge.enabled` false → true | **exit 1, 1 failed**: only "the switch is off on main" |

**The rest, on the pinned tree:**

| Gate | Result |
| :--- | :--- |
| CI's other 20 sim/director lines: aim_throw, bark_reads, blur_loop, carryon, flee_brink, floorlift, hold_answer, horde (127 rows), horde_lone, launch_cone, match_end, neutral_aim, plane, press_decides, shot_dodge, snap_rules, stray_beam, swing_landmark, wave1_levers, and sigafter_probe `--ci` | **all exit 0, 0 failed** |
| the golden, regenerated | **byte-equal to `0db715f4…`** (`golden-target.json`) |
| parity, with the target in place | **exit 0, 89 rows, 0 FAIL**, golden check passed |
| `validate.js`; the determinism lint and its self-test; the two-fighter ratchet | 351 files, 0 errors; ok; ok; 329 against 365 |

With the pins, all 23 of CI's sim/director lines pass on the window tree.

**Records:** `docs/director/runs/f27e3e6eb/w9b-opening-pins/`, with these folders:
- `ctl/`, `pin/`, `break/` and `rest/`: each run's output, its log and the gate lines;
- `gold/`: the golden and parity run with the lints;
- `scripts/`: the build, pin, lane and broken-row scripts.

## What the pin costs

The pin covers the whole process, as window 8's did. That includes `grab_charge_check`'s computer matches ("no grab tell begins from outside the catch's reach; no fighter starts two inside lockout"). Those rows passed on the band too: they aren't among the control's 11. So they lose the new opening's ground and nothing else.

These checks test director rules, not where a fight opens. World's own checks cover the band.
