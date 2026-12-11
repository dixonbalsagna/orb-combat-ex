# Horde poses: the pack's tells, the fallen and downed, the flinch and the worn read (Animation, 2026-12-06)

For the EP's brief on Simulation's horde first size (`docs/sim/pending/horde-first-size/`, README "What playable in Orb's build still needs"). Render only, behind the horde switch.

## What it does

| Picture | When (the sim's phase of the body, `f.hd.phase`) | How |
| :--- | :--- | :--- |
| **The wind-up tell** | a pack body winds up (3) | A sequence of the kind, fitted to the ticks between the wind-up's start and its blow's due tick (`hd.at`) and held at its last pose until the blow comes due |
| **The swing and the hang** | the blow came due (4: open) | The kind's swing over the open ticks, easing out over the last 10 |
| **The reel** | struck and still up (5) | Two reels in turn, thrown back then doubled over, one for every blow that does not fell ([pack-reel.md](pack-reel.md)) |
| **The fallen** | knocked out: sent 1 bh or launched (6) | Knocked off its feet and over onto its back, then `down.ko` (flat, limp) at 20 ticks, for as long as the sim keeps the body in the phase ([pack-reel.md](pack-reel.md)). Never a death |
| **The downed seat** | a seat is down (7) | `down.ko` over 10 ticks, held until the sim brings it back, then `gc.getup_quick` (cue `horde_up`) |
| **The half** | a flurry's light on a grunt counts half (`horde_blow`, text `half`) | A small nudge in place of the reel ([flurry-half.md](flurry-half.md)) |
| **The shrug** | a light or a bolt on a winding bruiser or speedster (cue `horde_shrug`) | The body gives under the blow and carries on winding up, with no flinch ([grunt-shrug.md](grunt-shrug.md)) |
| **The flinch** | a pack blow lands on a seat (`hd.taken` rises) | `react.stagger` for the blow's own `flinchTicks` (6 fodder, 10 bruiser, 8 speedster; `data/fight/horde.json`), picture only |
| **The worn read** | `hd.worn` of a seat: 0 more than half left, 1 half, 2 a quarter, 3 the last legs (`horde_worn`, `horde_last`) | `wound.sag` at weight 0, 0.25, 0.5, 0.7, eased over 24 ticks. Stances, never a bar |

**The three tells** (Art's concepts, `art/concepts/horde/`, read and not copied):
- **Fodder:** both fists lifted overhead for a slow overhead smash, hauled up from head height, hands wide apart, then both dropped low and left hanging.
- **Bruiser:** one arm cocked far back and up behind the head, shoulders wound away, then swung through and across.
- **Speedster:** a deep crouch and a last sink, then a long lunge with the back leg trailing level.

**Reduced motion:** only the body's reactions are calmer: the flinch at weight 0.6, the reel at 0.85 (it is how the player reads blows landing). The tells, the swings, the worn read and the falls stay whole, because they are what the player has to read. (The capture tool's reduced mode forces reduced motion, so a still taken in it shows the calmer reactions.)

Everything is data: `data/anim/horde.json` and the wave `horde1` (`render/anim/tools/waves/horde1.mjs`, prefix `hz`: 6 sequences, 17 poses). `RenderAnim.horde_poses`; `--no-horde-poses` is the before.

## What it reads, for Rendering (the interface; nothing is written)

Animation reads the sim's state and sends nothing back. No new event is needed: the cues stay Audio's, VFX's and UI's.

| Read | Where | Used for |
| :--- | :--- | :--- |
| `S.hordeOn` | `SimState` | the first line of the layer: with it false nothing runs |
| `f.hd.phase`, `f.hd.kind` | each body | which picture; the kind picks the tell |
| `f.hd.at`, `f.hd.t` | a winding body, an open or reeling one | the wind-up's length (due tick less now), the open and reel windows |
| `f.hd.taken`, `f.hd.worn` | a seat | the flinch (a rise in blows taken), the worn stage |
| `SimHorde.packCfg(kind).blow.flinchTicks` | data | the flinch's length (the page calls it "the picture's number") |
| `S.horde.mark[k]` | the run | which seat a pack body struck, so the flinch has the right kind |

**Fall flight:** a felled body moved to a flight slot keeps its pose and state ([carry-pose.md](carry-pose.md)).

**For Rendering:** draw a body in phases 6 and 7 as any other body; its `AnimFighter` gives the limp pose. A felled place that refills at once (2 ticks) is the same body and `AnimFighter`, drawn upright again on arrival (checked). The fallen picture of a **sent** body lives about 5 ticks, a **launched** one until it lands and goes away.

## The solve, three changes while a horde beat plays

A beat of the layer sets `_hd_snap`. While it is set:
- the **join smoothing** leaves the pose alone (it took each quick change of the arms for a jump and dragged the body back to the pose before);
- the **flight layers** (the burst and brake poses) are skipped (they swept the raised fists back down);
- the **passive ragdoll** is at the weight a thrown blow gives it (0.3).

Found by reading the finished pose after each step of the solve: the raised fists stood at 88 after the layer and at 27 after the flight layers.

## The checks (`_test_horde_poses` in `anim_check`)

| Row | What it reads |
| :--- | :--- |
| the poses | 17 poses of the wave, each in a sequence, each within the joint limits; the data names a sequence for each kind's wind and swing |
| each kind winds up | at least the sim's windup ticks (14, 18, 12), then swings |
| fodder | both fists 19.2 above the head, 15.6 apart (10 and 14 wanted: rulebook h05, hands apart), then both dropped to 45 or lower |
| bruiser | the arm 30.4 behind the pelvis (22 wanted), the other hand 4 or more ahead, the swing 14 or more ahead |
| speedster | pelvis down to 8.4 (32 standing; 18 or lower wanted), then a lunge of 14 or more and a reach of 30 or more |
| the reel | back 8 or more units |
| the fallen | a launched body stays limp: head no higher than 16 from tick 12 while in the phase (68 standing); a sent one is at 40 or lower by its last tick |
| the downed seat | limp at tick 20 and 45 (16 or lower), standing 45 ticks after the wave's end (55 or higher) |
| the flinch | the layer's own length is the data's flinchTicks for each kind (6, 10, 8) and the head is more than 3 units off for at least 3 ticks |
| the worn read | the weight rises with each stage |
| the joint limits | 0 joints past a limit on screen over 900 ticks of a horde match, all five bodies |
| off | with `--no-horde-poses` in a horde match, and in a match with no horde, no horde picture plays |

Rulebook rows: **h05** (the wind-ups of 12 ticks or more: the loaded limb at shoulder height or lower and no limb above 80 until the last 6 ticks; both-hand blows keep the hands apart) and **h06** (the deep sink: the striking limb loaded, the other hand up). The fodder's fists pass 80 only in the tell's last 6 ticks.

## Not done, and what is left

- **A seat's own blows draw nothing.** X, Y and B in a horde match have no exchange, so no strike beat plays: the body stays in its guard (measured: the hands move less than 1 unit across a thrown light). It needs a beat driver that does not need an exchange. Not in the brief; the largest gap left.
- **Eyes shut:** the mannequin has no eyes. The limp pose is the knock-out's; a closed face, if the draw has one, is Rendering's and Art's.
- **A downed seat stays where it was.** The sim does not move it, so a body in the air lies flat in the air.
- **The worn read is subtle** at the first stages by design; Art's weak-fighter body will want its own sag pose.
- **The wave loads on the first horde frame** (17 poses, once); with the switch off it never loads.
- **The training fighter is the stand-in body.** The poses are generic, so Art's weak-fighter body takes them until its own are drawn.
- **A beat is faded, not blended, when the sim spoils a wind-up** (a blow landed, the player went down): 4 ticks.
