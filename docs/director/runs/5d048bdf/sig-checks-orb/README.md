# Three signature checks in Orb's state (sig-checks-orb)

Encounter, 21 December, for the EP (urgent, Orb's copy). CI's first run of the chain (9d7431f2a) failed `orb-state-c` on three of Encounter's checks:
- `morning_fixes_check`: 3 rows ("a working fire-back is answered: a struggle, stick_start, no refusal", "it costs the smallest stage's 12", "one it can't pay says ki, once, and isn't answered");
- `push_mode_check`: 1 row ("a signature answered by the stick's fire-back: a struggle");
- `outside_check`: 1 row ("a beam meets an enemy across first": the warning, and the beam stopping on that enemy).

All five pass in main's data.

## Why

Since sig-off-face, these checks fire their signature by the stick, held to its top. In Orb's state the beam trial is on, so the stick's beam is the beam in space, not the travelling beam whose fire-back, warning and stop these rows test. The trial's own rows are `beam_trial_check`'s. My sig-off-face gates ran these three in main's data only.

## The fix

Each of the three sets the beam trial off for its run (`DirBeamSpace.setForce(0)`) and puts it back at the end. None of them reads the trial otherwise; they only borrow its aim helper, `sectorTo`. Nothing in the game changes.

## The patch

`sig-checks-orb.patch`: `sim/director/tools/morning_fixes_check.gd`, `push_mode_check.gd` and `outside_check.gd` (6 lines in). Applies on 5d048bdfa.

## Gates

On 5d048bdfa with the patch:
- **Orb's state as CI builds it** (57 keys of 54 rows, the six Pile-On switches on): `morning_fixes_check`, `push_mode_check` and `outside_check`, each 0 failed. Before the patch: 3, 1 and 1 failed, as on CI.
- **Main's data:** each 0 failed.
- The data job: 47 steps, 0 failed. 0 CR bytes.
