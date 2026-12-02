# A brawl's charged stick blow does not show on the body (Animation, 2026-12-02)

For a joint brief with Encounter. Two gaps. Measured in one staged brawl: the Protagonist, stick held toward from tick 33, stage 2, let go at 83, striking distance, `grabCharge` off and on alike.

## 1. A held stick shows the quick blow's chamber, not the charged one

| Tick | Sim | On screen |
| ---: | :--- | :--- |
| 33 | `stick_start` toward; a medium is thrown with the **quick** piece | |
| 36 to 82 | `stick_charge`, `stick_stage` 1 (45) and 2 (61) | `pz.heel_thrust`'s chamber, held |
| 83 | `stick_release`; the piece becomes `drive_palm` | the strike starts |

So "the charge reads by its direction" is true only of the charge planted at range. In a brawl all that changes while he holds is the coil.

**Why:** the director picks the charged piece at the release (`sim/director/stick.gd`, `_release`, `chargedPiece`), so the beat the body holds is the quick one's.

**What it takes:**
- **Animation alone,** while a fighter has one charged piece a direction (true of the Protagonist and the Anti-hero): from `stick_charge`, my held layer draws that direction's charged chamber, as the planted charge already does, and blends to it over 6 ticks.
- **Encounter,** for a fighter with two or more (the reference pool has two): choose the piece at stage 1 and name it on `stick_charge`. `chargedPiece` also moves his last-piece memory, so moving the choice earlier is a sim change with a golden move.

## 2. The release lands before its blow can be drawn

| Tick | Sim | On screen |
| ---: | :--- | :--- |
| 83 | `stick_release` | smear; `drive_palm`'s chamber |
| 84 | **damage** (37), the send | the trunk still as the chamber has it; only the striking hand is solved onto the rival |
| 85 to 90 | | eases back to guard |

The contact pose was not drawn on any tick of this release. The old chamber hid it, because an arm already stretched out passed for a thrust. The chamber drawn back at the ribs did not (the EP's `brawl_hit.png`), so the brawl keeps the old one.

**Why:** `_release` lands the blow "on the next live tick, or as it arrives" (`b.t = ex.t + dt * (lead - 0.25)`, `lead` 1 at striking distance). The piece's release is authored with 4 ticks of load before contact.

**What Encounter would need to change (either):**
- A charged release lands no sooner than **4 ticks** after the let-go (the piece's `ticks.load`): `lead = max(lead, load)`. It changes timing and balance, and the golden.
- Or keep the timing and accept that the body must jump to the blow.

**My side, render only, no sim change:** when a release's lead is shorter than its load, draw the **contact pose from the damage tick** (a smear on the tick before, then the follow-through), instead of playing the load it has no time for. I have not traced which of my blends holds the trunk back; that is the first job. This alone may be enough, and it should be tried before asking for timing: a one-tick release is what the player pressed for.

**Check to add with the fix:** on the damage tick of a charged release, the striking shoulder and pelvis are within a few units of the contact pose's.

## Not measured

Stage 3, a release that has to close a gap (more lead), the other three directions, the Anti-hero.
