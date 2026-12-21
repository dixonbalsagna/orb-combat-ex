# Review: VFX's two going-native plans (the stand-in, 2026-12-21)

For the EP. Read: `docs/vfx/aura-body-plan.md` and the High-tier addendum in `docs/vfx/ballistic-building-plan.md`, against `docs/ep/taste.md` and the seven rules in `docs/ep/proposals/going-native-what-orb-would-want.md`. Paper against paper: nothing was built or run. Where I speak for Orb it is my estimate.

## Verdict

**Both plans are sound and I would let both go on to their first slices once the points below are answered on the page.** The split into identity (equal on both tiers) and richness (the High tier only adds) is the right shape and better than my own rule stated it. Both name the low-tier twin for every part, cost the new brightness first, keep the sim out of the drawing, and wait for Tools' native capture before anything faces the look gate.

One finding needs Orb. The rest are fixes VFX can make on paper.

## The finding that needs Orb: the two-marks rule

The aura plan lights the lifted rocks, the dust and the cracks with the aura, and draws a contact line where the aura meets a lifted rock. That only works if the aura and the rocks are on screen together. Today they never are:

- the aura is on while charging, attacking or in a struggle;
- the rocks stand down while a fighter charges or transforms (`render/vfx/rocks.gd`), because of the rule Orb accepted on 2026-10-01: no single moment shows more than two of the seven power-up marks. A charge is already two. That rule lives on as Animation's creative rule k01, changed only on Orb's word.

The plan keeps the other old caps as defaults (uneven, no ring, no wind lines) but does not mention this one. My own item 4 ("rocks and dust lift round a fighter powering up") leaned the same way without saying so; that is my miss.

So either the plan is drawn inside the rule (the rocks and the lit ground belong to the standing, powered-up fighter, and the aura lights them only in the moments an aura and rocks may share), or the rule changes. I cannot change it. **My guess is that Orb would lift it for the power-up moment:** Orb's words of 2026-12-20 ask for more destruction "as they power up through transformations", and the rule came from a screen that no longer gates looks. But it is Orb's own accepted rule, so it is one plain question for Orb, and best asked with a picture: the same top-tier power-up, with the rule kept and with it lifted.

## VFX's two questions

**1. How big may the rock cloud be (24, and 48 at full power, against today's 5 and 10)? It does not need a question to Orb; it needs Orb's eye on a picture.** I think Orb would say yes to a much bigger cloud at the top: "rocks levitating around a powered-up individual look cool", and Orb asked for more ways to show higher strength. Build the first High-tier picture at 24 and 48, with these conditions:

- **The Low tier's rocks are the High tier's biggest rocks.** The plan calls the arrangement "for a given seed and count" identity, but the counts differ, so the two tiers would draw two different clouds. Make the 5 and 10 the largest pieces of the 24 and 48, same places and sizes, and let the High tier add smaller ones between them. Then the silhouette check has a chance.
- **Chunky, not confetti.** Keep a few pieces big and let most of the new ones be small. A cloud of 48 middling rocks reads as clutter and walls off the other fighter.
- **A cap for the pane.** Four seats at full power is nearly 200 pieces. Say what the pane's cap is and who keeps their rocks when it is hit.

**2. Does the crack glow stay tied to power tiers 3 and 4? Yes, as Orb would have it, I think.** Each tier should read stronger than the last (the roadmap's own exit test for escalation, and Orb's ask for more ways to show strength). A glow at every tier leaves the top nowhere to go. Cracks without glow at tiers 1 and 2, a thin glow at 3, the full two-band core at 4. The colour is the player's saved aura colour on every fighter, made or preset. This also shows in the picture, so Orb can overrule it by looking.

## Aura plan: fixes on paper

1. **How much a thing covers is identity, not richness.** Rule 3 says nothing the player needs is in one tier only. Rocks "behind the body plane" are still in front of an opponent who is deeper in the scene, and 48 lit meshes cover more of that opponent than 10 quads. Add to the identity list: the area and opacity that rocks, dust and spray may cover is equal on both tiers, and no piece on either tier covers any fighter's box, not only its owner's. Give the check a still with the opponent one lane deeper.
2. **"Faint and wide" for the far shell is where haze gets in.** Say how faint is drawn: a flat band of lower contrast with a hard edge, not a see-through falloff. And the far shell cannot be wider than the Low tier's outer layer, since the reach is identity; the plan should say so in part 1, not leave it to the overlap check.
3. **One owner for the aura's light on the world.** The plan asks Rendering for "one aura light a fighter". Rendering's Forward+ plan (my item 1) will define the same light. Agree before either builds: Rendering owns the light, VFX says what each energy emits.
4. **The dust sheet round the feet** needs a height limit stated (below the shin, say) so it never hides the feet's contact with the ground. That is where a player reads standing against hovering.
5. **The water bowl's spray** at the top tier is High only. Either it stays under the rim's height or the Low tier gets a flat twin of it.

## Skyscraper addendum: fixes on paper

1. **From flying pieces to the lasting heap, with no pop and no fade.** The pieces thrown by the crash are not kept, and the heap is drawn fresh from World's record. The plan does not say how one becomes the other. If hundreds of pieces vanish and a heap appears, that is a pop; if they fade, it is the fade Orb rejected. Say it: for instance the heap rises as World's record grows and falling pieces end by landing on it.
2. **Dropping pieces that would cover a fighter makes a clean bubble round the body,** which on the High tier's hundreds of pieces will read as a marker. Prefer a spawn rule (no piece is thrown toward the camera side of a fighter) to dropping pieces in flight, and state that the Low tier follows the same rule.
3. **The dust's cover is identity.** The lit dust tunnel hangs for a few seconds on High. Its footprint, opacity and life must equal the Low tier's, with only the two-band light added, or a fighter lodged in a tower is hidden on one tier and seen on the other.
4. **The tier step is timid.** Counts grow 1.15 a tier, so the top tier throws about one and a half times the base. Orb asked for destruction that grows through the transformations. The look gate's base and top pictures must be told apart at a glance; if they cannot, raise the step before raising the High tier's multiplier.
5. **Keep the big pieces big.** Five times the count is not the point; floor plates and slabs the size of a fighter, falling with weight, are. Ask for the size spread on the page, and route the landing of the big ones to Audio's building-impact plan so they are heard.
6. **The 1,500 pool is a guess** and the plan says so. Performance's number comes before the first look, since no effect may cost frame rate.

## What I checked against, in short

| Rule | Aura plan | Skyscraper addendum |
|---|---|---|
| One look, two strengths, twin named | Yes, per part | Yes |
| Crisp, cel-shaded, none of the rejected list | Yes, but see the far shell | Yes, but see pieces to heap |
| Nothing needed in one tier only | Gap: cover, and the other fighter | Gap: dust cover, the bubble |
| A saved aura is the same on both | Yes, with a check; fix the rocks | Not applicable |
| Drawing never feeds the sim | Yes | Yes (World's record, the sim's cue) |
| Threads | Not applicable | Not applicable |
| Brightness costed first, both modes | Yes | Yes |
| Taste page: nothing over or between fighters | Gap: the opponent | Gap: the bubble |
| Taste page: no frame-rate cost | To measure, said so | To measure, said so |
