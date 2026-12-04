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

## 4. The other brawl enders have the same cut-off

In 24 computer matches (one minute each), 22 hits ended a brawl: **19 never drew their contact** (16 launchers, 3 charged heavies; the other 3 had no blow of the attacker's on screen). The sim ends the exchange on the contact tick itself, so the strike layer stops one tick short every time.

### Launchers (`--no-ender-contact` to turn off)

A launcher that ends the brawl is drawn as a **rising strike in two beats**, whatever piece was thrown:

| Beat | When | What |
| :--- | :--- | :--- |
| the hit | the damage tick, held through the freeze (about 7 ticks in the game) | the striking part is **in the blow's spark**, which the sim spawns `SimDamage.SPARK_UP` units above his feet (34, his waist; the render reads the constant) |
| the follow-through | 4 real ticks from the first tick the clock moves again, then held | the arm carries on up past his chest and chin to the overhead reach; the hand lets go of the spark as it goes |

The rise counts **real ticks**: the launch's slow motion makes the game clock take many times as long, and on that clock the arm was still forward when the camera had left.

| The piece's limb | What is drawn |
| :--- | :--- |
| hand, elbow, head | the fighter's rising strike, `sn.ender_p` (open palm) or `sn.ender_r` (fist): `hit` is sunk low with the elbow under the hand, `up` the reach (one arm, both feet down, the hand not above 80) |
| foot | Protagonist: `pu.su_ball_heave`'s rising kick. Anti-hero: `ru.su_knee`'s knee; both aimed at the spark |
| knee | its own, aimed at the spark |

Aimed **down** (stick quarter 3) it keeps its own key.

**Why not redraw each piece:** there are 17 launcher pieces (8 and 9), most are in the charged heavy's pool too, and many are falls, hooks or turns by design. One ender drawing leaves every piece as it is everywhere else.

**The folded arm** was mostly the aim: at the hit the fighters are much closer than the keys assume (the straight arm of `pu.su_blade_jaw` would end 34 units past his jaw), so the solve folded the limb back to reach him. For these landed blows the body is set back instead, as far as the limb still reaches (`LANDED_BACK`, 40 units at most).

### Charged heavies: built, OFF (`--ender-heavy`)

The same drawing, each with its own key. By eye over the 23: **8 clearly better** (`su_edge_step`, `su_blade_jaw`, `su_edge_unwind`, `su_palm_heave`, `su_ball_heave`; `su_ram`, `su_knee`, `su_fist_heave`), 5 about the same, **10 worse than today** (`su_drive`, `su_elbow_jaw`, `su_blade_fall`; `su_heel`, `su_plate`, `su_hook`, `su_elbow_heave`, `su_hammer`, `su_edge_legs`, `su_fist_unwind`): folded or bent over the rival, or standing off him. So they are left as today until their keys are redrawn.

### Check

`_test_brawl_enders`: staged launcher, full charge and stick for both fighters, and an arm launcher of each forced to the rising strike (the hand within 16 of the spark on the hit, 6 as built, and over his jaw afterwards, 11 and 13); the sim hash is the same on and off, no joint past a limit.

Stills of every launcher and heavy, not in git: `docs/animation/private-img/brawl-enders/` (`launchers.png` and `launchers-fallback.png` at the hit, the `-plus11.png` pair after the rise, `rise.png` tick by tick; `heavies.png`, `heavies-fallback.png`). Not captured: a launcher aimed toward, away or down, and flying (these brawls stand).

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

Stage 3, a release that has to close a gap (more lead), the away direction, up in the check (it is only in the stills).
