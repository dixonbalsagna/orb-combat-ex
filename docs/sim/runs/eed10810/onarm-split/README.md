# The on-arm pre-brink split, Hard (Simulation, 2026-12-01)

The probe from `docs/sim/onarm-prebrink-split-plan.md` (6366f853), run on main. **Main** here is eed10810, and its sim and data are the same as today's HEAD 1eac53dc. It asks where Hard's on arm spends the extra time before the first brink.

## The run

**Arms:**
- **Off:** main as it is.
- **On:** QA's five trial rows, applied in the scratch tree with Tools' `applyRows`. The rows are `beam_trial`, `grab_charge`, `landmark_swing`, `ballistic_shots` and `flee_rules`, and each run's WAVE_RUN line proves them on.

**Matches:** Hard, seeds 1001 to 1024, default and swap slots: 48 pairs, with no script errors. Each arm ran one job at a time, through `tools/godot-run.sh`, at below normal priority.

**The probe:** `scripts/onarm_probe_make.py` builds it from QA's `wave_read.gd`, adding two ledgers and nothing else, so every match plays as QA's read plays it.
- **Buckets.** Each tick goes to the first bucket that holds, in this order: struggle, beam, grab, back turned, running, exchange, apart.
- **Wear.** Each tick's wear rise on a fighter is split over that tick's damage events on him, by amount, up to his own first brink. A rise with no event is "unknown"; a fall is "faded".

`summary.txt` is `scripts/pp_sum.py` on `out/`.

## What it says

| | Off | On | On − off |
| :--- | ---: | ---: | ---: |
| Match length, mean | 499 s | 582 s | **+83 s** |
| First brink (either fighter), mean | 430 s | 502 s | **+72 s** |

**Where the extra time before the first brink goes** (a match, mean; the buckets sum to +75 s):

| Bucket | Change |
| :--- | ---: |
| running (a flee or chase spell) | +31 s |
| apart | +28 s |
| exchange | +22 s |
| back turned (flee rules) | +15 s |
| beam | +5 s |
| grab | −7 s |
| struggle | −18 s |

**The on arm doesn't hit softer.** Wear a fighter-minute before the brink is 377k off and 369k on (−2%). The extra time comes from wear that fades and has to be earned again.
- **What fades:** wear that faded before each fighter's own brink rose from 1.96M off to 2.72M on (+0.75M).
- **Net wear at the brink is the same:** 3.67M off, 3.66M on.
- **Re-earning the faded 0.75M** at 369k a fighter-minute is about 2 fighter-minutes, or about 61 s a match. The slightly lower rate gives the rest.
- **Where it fades:** wear fades outside an exchange (`wounds.gd` step). The on arm spends about 58 s more running or apart before the brink, and some of that time is fade.
- **Already held:** the flee rules stop fade only while the fighter's own back is turned (F7).

Unknown wear on the on arm is 6.5k, about 0.1%.

## What it means for a lever (Game Design's call)

**The lever is in the fade, not the damage scale.**
- **L4's `wearPerDamage`** (300 parked) scales wear for both arms and every match, so it moves the off arm too, which is in band.
- **What fits the split:** less fade, or less time apart, in the on arm only. Two examples:
  - no fade for either fighter during a running spell, an extension of F7 to the chaser and to the fleer facing forward;
  - a longer quiet wait before low-wear fade while the flee rules are on.
- **Gated by the trial's switches,** either is off on main and moves no golden until the combat set lands.

## Golden window

**The probe needs none.** It is scratch: it changes no file in the repo.

**A lever behind `flee_rules`** (`S.fleeOn`) is golden-neutral on main. It would ride the combat trial set's golden window. A lever that changes `wounds.json` for every match would need its own window.
