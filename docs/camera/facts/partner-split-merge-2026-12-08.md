# Partner, split and merge: what the camera does today (Camera, 2026-12-08)

A read-only fact sheet for Orb's co-op ask: close in on your partner to team up, split off to take an enemy elsewhere, and always know who you're attacking. It was read from the code on main; nothing was built or run. Numbers are `render/camera/camera_params.gd`'s.

## 1. One picture or two panes

The rig frames a **pair**, and every split rule reads the pair. Who the pair is depends on the mode:

- **Pile-On (horde) for two, on one PC.** The pair is the two seats, the two players. So "close in on your partner" already means "the panes merge", and "split off" already means "the panes open". Each pane frames its seat plus the pack bodies fighting that seat (`S.horde.mark`). A player alone never splits.
- **Pile-On over the network.** Each PC runs the same rig on the same sim, so the rule is the same. I haven't checked which seat each PC puts in which pane (Netcode's call).
- **Versus 2v2.** It is two separate 1v1 fights on one planet, the second pair starting half a ring from the first (`sim/core/stage.gd`). Each fight's pair is a player and their opponent. The rig steps on the sim's current state, which between ticks holds the first fight, or on a LAN PC that player's own fight. **Your partner is never in your camera's pair:** the split is between you and your opponent, and your partner is in the other fight.

The rule is by size on screen, not raw distance:

- **Split** when keeping both in one view would make a fighter shorter than R_SPLIT, 0.055 of the screen's height.
  - The player's split setting moves this line: later 0.040, standard 0.055, sooner 0.077.
  - The condition must hold for SPLIT_DWELL, 0.25 s. While they are still moving apart, WIDE_HOLD adds 0.4 s.
  - A pair parting faster than 1,500 units a second is judged on its size 0.35 s ahead (SPLIT_LOOKAHEAD), so the split comes before the view has zoomed out.
  - It opens over T_OPEN, 0.45 s, or T_OPEN_URGENT, 0.20 s, when a fighter has already left the view or was knocked away.
  - No split happens in the match's first 3 s (SPLIT_LOOK_FROM); the opening keeps both in one view.
- **Merge** when a fighter would stay taller than R_MERGE, 0.07 of the height.
  - The condition must hold for MERGE_DWELL, 0.40 s, judged 1 s ahead (MERGE_LOOKAHEAD) for a pair still moving apart, so a pair that is only passing doesn't merge.
  - It closes over T_CLOSE, 0.55 s. While merging, the zoom comes in no faster than MZ_RATE.
- The gap between the two lines is the hysteresis: a pair hovering at one distance doesn't flicker between one view and two.
- Every open and close is eased. Cuts are kept for named reasons, such as a relocation.

## 2. What you see of partner and target when apart

- **Your pane** frames you and the bodies assigned to you. In Pile-On those are the pack bodies fighting your seat; any in reach (8 body heights) are framed like a partner, at full weight.
- **The other pane** is your partner's in Pile-On, or your opponent's in a 1v1 or a 2v2 fight. A pane belongs to a player. A third body never shrinks your frame.
- **Pointers** (UI's):
  - the rival's filled edge pointer with its distance in fighter heights (`ui/widgets/ui_split.gd`), shown in a split or whenever the rival is off screen;
  - for bodies the framing left out, hollow numbered triangles at the edge of the fighters' space (`ui/widgets/ui_many.gd`), at most four, steady, never blinking.
- **The ring map** shows the pair on the wrapped planet and each pane's arc.
- **2v2:** your partner has no pointer and no pane today. The planet map marks them only as a "call" when they're on the brink in the other fight (`ui/widgets/ui_planet_map.gd`). The planned teammate distance chip (`docs/camera/two-v-two.md`) isn't built.

## 3. "This is who your next press goes at", without markers over fighters

Who a press goes at today:

- **Pile-On:** a seat's press lunges at the nearest pack body inside the lunge's reach, preferring the stick's side when the stick is held (`sim/director/horde.gd` `_pick`). The pick isn't kept between presses; it's chosen at the press.
- **Versus 2v2:** always your own fight's opponent.

What the camera could do (none of it is built; all of it is easing, with no overlays):

- **Lean.** Ease the pane's focus toward the body a press would pick now. It's the many-body pull that already exists (MANY_PULL, MANY_PANE_PULL), weighted to the pick. It needs the sim to publish the would-be pick each tick as a read-only field, so the camera never re-derives it.
- **Keep.** Hold the would-be pick at full framing weight, as an in-reach body is held, so it is never the body the frame drops.
- **Hold still.** Never change the pick's framing during a hit-stop or an exchange's beat, so a stray stick tilt can't swing the frame mid-blow.

The strongest cue isn't the camera's. The fighter turning to face the pick, and a wind-up aimed at it, belong to Combat and Animation, and they read better than any camera move. The UI's existing pointer colours could also tint the picked body's hollow triangle when it's off screen (UI's call).

## 4. What "regroup" and "break away" would need

- **Pile-On:** the merge and split rules above already are regroup and break away. A regroup move (fly to the partner) needs nothing new: closing the distance merges the panes once a fighter would stay above 0.07 of the height for 0.4 s. A break-away opens the split by the same rules, urgently if it's a fast launch apart.
- **Versus 2v2:** regrouping means the pair changes from you and your opponent to something that includes your partner. That is new: the `two-v-two.md` "focus switch", eased over about 0.5 s, plus a decision about whose fight the frame follows. If the two fights meet, the sim's stage merges them and each fight's swing turns together or not at all (Simulation, Netcode).

Traps:

1. **A merge that snaps mid-rush.**
   - Main snapped the picture when a split started closing during a rush's hit-stop. The parked rush-closing fix (be1d7420) eases that offset out.
   - A rush that stops dead left the soft catch coasting 280 units past the pair. The parked horde-tail fix (d815604e) caps that in a horde one view.
   - A regroup *is* a rush toward the partner, so test both fixes with it.
2. **Merging onto a moving pair.** MERGE_LOOKAHEAD only judges a pair moving apart. Two players flying toward each other at speed merge on arrival and may overshoot into a split again. Test that a regroup that ends in a pass-by doesn't pump.
3. **Tall spreads.** One view framing a seat high in the air and a body low on the ground can leave one under the frame's edge for a moment (horde read run 787, 17 ticks). A regroup from the air meets this.
4. **The first 3 s.** No split happens then, so a break-away in the opening stays in one widening view.
5. **The pick changing at a press.** A lean that follows the would-be pick must ease. It may change every tick while bodies jostle, so it needs a small hysteresis, like the partner rule's 1 body height (MANY_PARTNER_BH).
