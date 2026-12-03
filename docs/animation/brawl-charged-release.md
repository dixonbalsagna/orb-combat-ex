# A brawl's charged stick blow on the body (Animation, 2026-12-02)

Two gaps, both found in one staged brawl, both now closed **on the body only**. No sim change: the sim state hash is the same with the fixes on and off.

## 1. A held stick showed the quick blow's chamber

While the right stick is held in a brawl the beat on screen is the **quick** piece: the director picks the charged piece at the release (`sim/director/stick.gd`, `_release`, `chargedPiece`). So all that changed during the hold was the coil.

**Fixed (render):** from the stick's stage 1, while the fighter has exactly **one** charged piece for that direction, the held layer draws that piece's chamber (its first key, on the striking side) with the heavy row's coil, blended in over `agency.charge_plant.in_ticks`. It drops the tick the stick is let go, and the strike starts from the same pose on the same side.

**Not covered:** a fighter with two or more pieces a direction (the reference pool has two). That needs the sim to choose the piece at stage 1 and name it on `stick_charge`; `chargedPiece` also moves its last-piece memory, so it is a golden move (Encounter).

## 2. The release landed before its blow could be drawn

| Tick | Sim | Was on screen |
| ---: | :--- | :--- |
| release | `stick_release`; the piece changes, contact is 0.75 ticks ahead | the chamber |
| +1 | damage, the send, and **the exchange ends** | the trunk still in the chamber; only the striking hand solved onto the rival |
| +2 on | | eases back to guard |

**Cause:** no blend of mine was holding the trunk. The charged blow sends the rival (`stick_full_send`, then the brawl ends), so the director **ends the exchange on the damage tick**. The strike layer only runs inside an exchange, so it never drew a contact frame; hit-stop freezes the clock, the half-way snap pose stayed up, then eased back.

**Fixed (render):** a released charged blow is remembered as last drawn. If it lands (`damage` from that fighter within 6 ticks) and the exchange is gone before its contact was drawn, the contact pose is drawn from the damage tick, then the follow-through and the recovery on the strike's own timings (`_landed_layer`). It stops if the fighter is launched, down or rushing. Where the exchange lives on, nothing changes: the strike layer draws contact as before.

**No timing change is asked of Encounter.** A one-tick release is what the player pressed for.

## 3. Follow-up: the landed contact aimed at the rival

The contact drawn after the exchange has ended was the pose as authored, so on the toward blow the hand sat high, by the rival's head. It now goes through the same contact solve as a strike in an exchange, with the point **latched where he was hit** (he is sent from there). Row `_test_brawl_enders`: the striking hand is 1 unit from him on the damage tick (21 to 22 without it). `--no-brawl-aim` turns it off.

## Measured (anim_check, `_test_brawl_charge`)

Distance between the two hands as drawn and as the pose has them, in rig units; "was" is with `--no-brawl-charge`.

| Blow | Held, from its chamber | At the damage tick, from its contact |
| :--- | :--- | :--- |
| Protagonist toward, `pz.drive_palm` | 1 (was 22) | 5 (was 68) |
| Protagonist down, `pz.plunge_blade` | 1 (was 85) | 5 (was 45) |
| Anti-hero toward, `rz.plate_ram` | 1 (was 23) | 3 (was 66) |
| Anti-hero down, `rz.hammer_drop` | 1 (was 33) | 3 (was 51) |

The check also holds that the hold and the hit are on the same side, and that the sim hash matches with the fixes on and off. `--no-brawl-charge` turns both off.

## For the eye (stills, not in git: docs/animation/private-img/brawl-charged-release/)

- **Up stick (`up.png`): better.** The hold is a crouched wind-up and the rising hit shows on the damage tick. Today the contact is never drawn.
- **Toward stick, the hit: better.** Today the arms stay where they were and drop back to guard; now the lunge lands.
- **Toward stick, the hold (`toward.png`): worse than today with this patch alone.** `drive_palm`'s own chamber is an arm already stretched out at the rival, held for as long as the stick is. It reads as a punch already thrown.
- **The add-on, `brawl-drive-hold.patch`,** draws the planted charge's own sequence (`sn.charge_drive_p`) for the brawl hold too. The arm no longer sticks out; it reads as a sunk guard. The drawn-back palm is mostly **hidden**, because the brawl is holding the striking arm on the far side. The old reason for keeping the old chamber in the brawl (the hit was never drawn) is gone with fix 2.
- On the let-go tick itself the strike layer still shows `drive_palm`'s own chamber for one tick, with or without the add-on.
- The contact drawn after the exchange ends is the pose as authored: it is not solved onto the rival, so on the toward blow the hand sits high, by the rival's head.

## Not measured

Stage 3, a release that has to close a gap (more lead), the away direction, up in the check (it is only in the stills), and whether other blows that end a brawl on their damage tick are cut off the same way.
