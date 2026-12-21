# horde_build_check in Orb's state (a grant on Simulation's check)

Encounter, 21 December, for the EP (urgent, Orb's copy). CI's `orb-state` job 2 of 2 failed 5 rows of Simulation's `sim/core/tools/horde_build_check.gd` on the chain's first run. In Orb's state, Pile-On's new switches are on (Tools' trial rows), and the check's rows are the first size's, written before them:
- "page section 1: a bolt that lands on a fodder fells it" and "a second charged shot fells it, sent 1 bh": with the juggle on, a spent body breaks open (phase 8) instead of falling;
- "the key off (as shipped): a fall gives nothing" and "G7: a place's power is 0 at every tick's end": energy on a fall pays out;
- "G3: the backstop ends a run as Time": the host's waves set the backstop by `capPerWave`.

All five pass in main's data.

## The fix (Simulation's file, so a grant)

`_npOff()` at the check's start turns Pile-On's seven switches off in the data: `toughByWave`, `juggle`, `knock`, `charge`, `beams`, `energyOnFall` and `play.hostWaves`. Each match's setup and the director's switches read the data (in a fresh process the director's forces are the data's). It also sets the core's `jugOn_`, which the setup's slot count reads. This is the same list Encounter's `horde_check` uses for its older sections (`PRE_NP`). The check names no director class: the core's `load_split` rule holds.

## The patch

`grant-simulation-horde-build.patch`: `sim/core/tools/horde_build_check.gd` (12 lines in). Applies on 5d048bdfa.

## Gates

On 5d048bdfa with the patch:
- **Orb's state as CI builds it:** 0 failed (5 failed before the patch, as on CI). The negative control (`--negative-control`) runs as designed: its row "a blast that counts nothing fells nothing" holds, 0 failed, the same as the original check.
- **Main's data:** 0 failed; the negative control the same.
- The data job: 47 steps, 0 failed. 0 CR bytes.
