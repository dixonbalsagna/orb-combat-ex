# Pile-On juggle: what Animation draws (plan, 2026-12-20)

For `docs/design/rulings-2026-12-20.md` sections 2 and 3 (and section 1's bruiser guard). Render only, behind the horde switch and the sim's `juggle.enabled`. Updated for Game Design's re-ruling the same day (the ground window, Combat's numbers). The poses are parked (`pending/juggle-poses/`); nothing plays them yet.

## Today

- A felled pack body is drawn limp and flat (`down.ko`) from the felling blow, in the air too. With a juggle, a broken body has to react to every blow instead.
- A reel is a standing reel, in the air too.
- A seat's piece in Pile-On is picked by weight only (hand or foot). The stick's direction plays no part.

## The pack body's pictures

Fifteen new poses on the generic pack body (holds `hz.hold.jg_*` in the pack's wave). Torso and limbs carry the read. Nothing glows.

| Moment | What the player sees |
| :--- | :--- |
| **Break** (the blow that spends the toughness) | A light: popped up and back, chest snapped open, legs trailing. A medium or heavy: folded round the blow and carried along its line |
| **Juggle hit** | It reacts on the blow's own tick, by the blow's direction: folded, arched back, or turned. Three poses in rotation, so a string reads blow by blow |
| **Hang** (the catch) | Limp in the air: head lolled, arms and legs hanging |
| **Falling** (left alone) | Back first, limbs trailing above it |
| **Open on the ground** (30 ticks after a landing) | Propped on one elbow, knees up, head raised: plainly not out, so the player sees it can still be hit |
| **A blow on the ground** | It bounces off the ground, limp, back into the juggle |
| **Slam** | Driven down belly up, limbs streaming above; flat on impact; then `down.ko` in the crater |
| **Down** | `down.ko`, never faded (as today) |
| **Unbroken blow in the air** | An airborne reel (two poses), legs hanging, not a standing one |
| **Bruiser's guard** (from wave 3) | A standing guard: forearms up side by side, never crossed, whenever it isn't winding up. A jolt on a guarded blow. It's the reason to go round |

During a juggle the view's launch spin is taken back out, so the body's lean comes from the blows. Under Reduce motion the reactions are calmer (0.85), as the reel is today.

## The fighters' strike

No new fighter poses. B or a right-stick down strike spikes it, with existing one-arm or leg pieces that drive down onto the chest:

| Slam from | Protagonist | Anti-hero |
| :--- | :--- | :--- |
| A down strike | `spike_heel` | `spike_knee` |
| B | `pr.axe_kick`, or `pu.su_drive` when charged | `ru.su_heel` |

Combat names the final pieces and owns the spike's look.

**Rulebook, the one new code need.** A juggle is a string of blows on an airborne body, so the piece picker must not follow a rising blow with another rising blow (rows s05, b14). It will read a list of rising pieces in `data/anim/horde.json`, and prefer Combat's `juggle` form pieces on a broken body. No clasped two-hand overhead ever (b05, s06), so `double_hammer` is left out. In the ground window, blows aim at the torso and limbs only and no stomp is picked (s09, RL-134). After it, nobody hits the body.

## What I need from the sim side (names are theirs)

Encounter (`horde.gd`) and Simulation:

1. A way to read a broken body (a phase or a flag).
2. A cue for each of: break, juggle hit, wall rebound, landing (open), ground hit, slam (the tick it lands), down. The hit cues need the blow's weight and its direction.
3. **At the press**, whether the seat's blow will slam (B, a down strike, or a catch after the cap). The piece is chosen when the blow starts.
4. A cue for a guarded blow on a bruiser, and a way to read that it guards now.
5. What `rot` does to a broken body in flight.

## Order

1. Poses (done, parked). Then the body's layer, once the cue names are known.
2. Wire to the real cues once named, then the look gate and a clip of a real juggle with the buttons shown.

## Risks

- The pack is small on screen. The hit poses must differ a lot in outline, or the pinball will read as one limp tumble. I'll compare silhouettes at game size before parking.
- A catch after the cap (6 blows or 2.5 s) slams whatever was thrown. Item 3 covers it if the sim can tell at the press.
