# Choosing your target and your partner: the input facts

Controls, for the stand-in's spec (Orb: always attack who you mean; co-op partners team up or split off). Read from main f27e3e6e and its data. Read-only: nothing built or run. Options are marked as options.

## Who you attack today

| Mode | Who a press goes to |
| :--- | :--- |
| 1v1 | the one rival (`SimRoster.opp`). No choice exists |
| Horde | **re-picked at every X, Y or B press:** the nearest pack body in lunge reach; with the left stick past half sideways, that side first (`DirHorde._pick`). The mark also moves to the nearest by itself when its body falls |
| 2v2 LAN "together" | your own fight's rival; a press near an enemy of the other fight is a single blow on his opening (`sim/director/outside.gd`) |

So the surprise targets today come from the horde's nearest pick, its re-mark on a fall, and 2v2's blow from outside. There is no focus button and no partner input.

## What each stick says at a press
- **Right stick (the strikes and the beams):** a screen direction, four-way, read as it passes the line (the next tick, or the same tick for a full flick with `fastSettle`). The director then turns left and right into **toward or away from your rival** (`DirStick.relative`); no direction is toward. Beams also get a 32-way aim (`rsAim`).
- **Left stick:** movement, live all the time (`heldMx`). In 1v1 it picks no target.
- **Could a stick choose the target?**
  - *Right stick, yes, with one clash:* left or right could mean "the enemy on that side". But "away" is its own move, so with a second enemy behind you, the flick that threw the away move now means "hit them". A rule must say which wins (option: it changes target only if somebody is on that side, and only on a quick flick).
  - *Left stick, weakly:* the horde does it already, but you hold it to move, so retreating while attacking points at whoever is behind. Use it only as a tie-break.
  - A beam's 32-way aim already says who a beam is for.
- Changing target flips what a screen push means (toward and away swap sides), so a change should come only from a press, never mid-build: the strike keeps the target it started with.

## Pad buttons: what is free
Taken on Arena (the default): left stick move; LT dodge; LB guard; RB energy; RT power; X Y B A attacks and context (and RT + each); right stick strikes; **R3 escape; L3 brace**; Start pause; Back hints.

| Control | State | Cost to share |
| :--- | :--- | :--- |
| **D-pad** | **free for nearly everyone:** it only mirrors the right stick when that setting is on (by itself for a pad with no right stick) | low. It takes the left thumb off the move stick (claw rule below) |
| Back | hints; reserved from remapping | low in co-op if hints move to the pause menu |
| R3, L3 | taken | a hold on R3 would delay escape. Not advised |
| Face, bumpers, triggers, chords | all taken (RB + A is the mine, LT + RT transform) | high. Not advised |

- **(a) Next enemy:** D-pad left and right (previous, next). Back = next when the mirror is on. This is the 2v2 paper's plan (`two-v-two-input.md`).
- **(b) Partner and break away:**
  - Option 1: **D-pad down** = "go to my partner" (your lunges and dash head there; no blow ever lands on them). Pressing next enemy ends it. D-pad up stays the "I need you" call.
  - Option 2, no new button: the partner is one more entry in the D-pad left/right cycle.
  - **Break away needs no new button:** R3 (escape) and LT away already do it. The spec only has to say they also drop the current target.
- Simple layout: D-pad, Back and L3 are all free. The left-handed swap mirrors these onto the face positions, no special case.
- **Right hand rule:** these are not attacks, so a left-thumb D-pad does not break "the right hand attacks". The claw rule applies: a press should hold the move stick about 6 ticks for every grip, or have a minimum gap (`two-v-two-input.md` section 3).
- **Room in the input record:** the second word uses 27 of 32 bits. Next, previous and partner need 3. It needs Simulation, Netcode and Tools lines.

## Keyboard (suggested keys, each unbound in its own layout today)
| | Next enemy | Partner |
| :--- | :--- | :--- |
| One player | U | O |
| One player, swapped (U is transform there) | J | K |
| Shared, left player | C | Tab |
| Shared, right player | 9 | 0 |


"Previous" can be skipped on keys. Avoid N, T, Y and the F keys (developer keys). The shared keyboard's rollover is untested with extra keys held.

## Confirming a switch with nothing over the fighters
- **Rumble (that player's pad only):** next enemy = one sharp high-motor tick; partner = two light taps. New short kinds, or reuse `brake_ready` and `form_prompt` (reuse blurs their meaning). Rumble cannot say left or right reliably.
- **Sound (needed: keyboard players have no rumble):** a short tick panned to the new target's side, a different tone for partner. Audio can pan today.
- A refused switch (no one to switch to) uses the existing refusal knock.
- Not Controls', but the clearest tell: the fighter turns head and body to the target (Animation), the camera frames them (Camera), a name at the screen edge (UI).

## Conflicts
- **Two-pad checklist:** none of its rows uses the D-pad, Back or a stick click, and its versus match has no partner or second enemy: the new presses do nothing there. A co-op version needs its own rows. A D-pad press on a returning pad must be swallowed like A is (row 6).
- **Approved layouts:** no binding Orb has approved changes. The two soft spots are Back (hints) for mirror-on pads and the D-pad mirror itself, which keeps priority.
- **Orb's rules:** beams stay on the right stick; the left stick still only moves and defends.
