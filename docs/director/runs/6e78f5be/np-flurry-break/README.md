# The flurry stops at the break (np-flurry-break)

Encounter, 20 December. Game Design's rulings of 20 December, §2: "the flurry stops at the break". The flurry's half (rulings 2026-12-11 §7) is about spending toughness, so it counts only on a body that isn't broken. A juggle's hits spend none, so none of them is half and none shows the lighter hit, and the body's flurry record clears when it breaks.

## What it does

- **`DirHorde._flurry` counts a broken body's lights whole.** It records nothing for them and says no `horde_blow` "half". The light that breaks a body can still count half, since it spends toughness on a body that wasn't broken yet.
- **The break clears the body's flurry record** (`_break`: each seat's last light on it, `F_L0` + the seat). Only a record that's there is written, so no body is resized.
- With the juggle off (main's data), no body is ever broken, so nothing changes.

## The check

- **T23 runs with NP's switches again.** It's out of `PRE_NP`, so in Orb's state its rows see the juggle.
- **T23's seeded runs gain a row:** half cues on bodies that were broken before the tick, 0; flurry records on broken bodies, 0. It also says how many breaks it saw. With the juggle off it says there were none to see.
- **T23 counts a light a bruiser's guard took as a light.** Its damage event's kind is "guard", and the game counts it in the flurry. The seats press X alone in these runs, so a seat's guarded blow is a light. A Pile-On blow's damage event carries no weight. This was the cause of the one "late" half seen with the six on (Encounter's T23 finding, corrected the same day): three guarded lights the check hadn't counted. No broken body was involved.

## Also folded in: grab_charge's Medium slip row (Combat's trace)

At full size (50 tries, without `--ci`), "Medium, always answering, every answer but a grab a slip: stick let go brawl" saw 1 try in 50 hurt the charge. Combat traced it (seed 22, the stick in a brawl, let go at 34) to a gap in the check, not the game. The computer's burst held back the hold's clock, so the stick was still at stage 1 at the release, and the computer never answers below stage 2, by design. `_seen` now counts a stick try as whole only if `DirBeamMove.stage(P)` is 2 or more at tick rel − 1. A try that isn't whole is left out of both of the row's counts, as before. CI's `--ci` size (10 tries) never met that try.

## The patch

`np-flurry-break.patch`: `sim/director/horde.gd`, `sim/director/tools/horde_check.gd` and `sim/director/tools/grab_charge_check.gd`, on today's main.

## Gates

On bfa6a8af5 with the patch, against the same commit clean, in all three Pile-On states. It also applies on 6e78f5bea, today's main, with Simulation's tick cuts.
- **Main's data:**
  - horde_check: 453 checks, 0 failed (1,763 s);
  - the 12 AI matches: 0 of 12 lines differ, 0 errors;
  - grab_charge_check: 0 failed at CI's size (`--ci`, 1,466 s) and at full size (2,960 s), where the Medium slip row failed before;
  - the data job: 47 steps, 0 failed.
- **Orb's state as CI builds it** (`orb-state.mjs` then `--check`, the six off), horde_check `--trial` by CI's three parts:
  - parts a, b and c: 176, 95 and 186 checks, 0 failed (458, 874 and 1,554 s);
  - the 12 AI matches: 0 of 12 differ.
- **The six on** (Orb's state with the six flipped on in the data), the same three parts: 176, 95 and 186 checks, 0 failed (459, 934 and 1,556 s). T23:
  - the masher: 224 of 390 lights half, every hard row at 0;
  - 62 breaks: 0 half cues on broken bodies, 0 flurry records left on them.
- `git apply --check` clean on bfa6a8af5 and 6e78f5bea; 0 CR bytes.
