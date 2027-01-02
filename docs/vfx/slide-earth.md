# Sliding bodies throw up earth (row `slide_feet_earth`)

Orb, 29 September: a character "dragging their feet or hands along the ground to stay upright, which leaves a deep trench, shatters concrete, and kicks up massive clouds of dust". In the copy of 27 December a knock back on the feet had two shallow lines and nothing else, and a beaten Pile-On enemy's slide had no earth at all.

One switch, off. It sets four keys in `data/vfx/plough.json`: `feet.enabled`, `every_slot`, `roll.enabled` and `slide_in`. It needs `plough_debris`. Picture only: the match is not written. It joins two earlier parks, `feet-slide` and `pack-slabs`, and replaces both.

## A rolling body

Most slides in a Pile-On are beaten enemies rolling (the match's `tumbleT`). A rolling body has **no pile, no stream and no long slabs**. Each time it strikes the ground:

- a kick of clods, 4 to 12 by force, knee to waist high (none on sand, only dust);
- one short torn patch, under a body height, turned over once and left there (sod or slab; none on sand or snow);
- one to three puffs of dust behind it.

Force is its speed, between 150 units a second (under it, nothing) and 1,400.

This also replaces the pile and stream that a player's body gets today once a throw slows into a roll. What was already piled lies where it is.

### The strike rule, shared with Audio

The match sends **no event** for a strike, only the roll's spin and angle. `VfxPlough.RollStrikes` is the one rule: a strike as the roll starts, then at each half turn of it (`roll.turn`), no closer than 6 ticks (`roll.gap_ticks`).

```gdscript
var rolls := VfxPlough.RollStrikes.new()   # your own, kept for the match; make a new one on a reset
for s in rolls.step(S):                    # once a sim tick
	# s.slot, s.x, s.z, s.speed (units a second), s.force (0 to 1), s.first (the roll has just started)
```

It reads the match and writes nothing, and does not look at this row's switch.

**A short roll strikes once or twice.** A half turn takes about a third of a second at the fastest tier 1 spin, so the middle roll of 27 December (0.4 s) gets the start and at most one more.

**The turns are not seen on a beaten enemy.** Animation draws a felled body flat on the ground and takes the roll back out of the pose (`render/anim/anim_fighter.gd`, the `_hd_limp` block). The earth marks the strikes; the body does not turn over them.

## A knock back on the feet

| knock back | in the sim | earth |
|---|---|---|
| on the ground, under 4 fighter heights (tier 1) | the director carries the body back; no slide, no trench | yes, read from the `knockback` event and how far the body moves a tick |
| on the ground, 4 or more (tier 2 up) | a skid on the feet (`slideFeet`) | yes |
| in the air or over the sea | a drift | none |

- A pile at the heels, ahead of the way it is going.
- Clods: a handful at once when the heels bite, then a stream while it moves.
- Two torn pieces at the bite and two more every 1.6 fighter heights: slabs off road, rock and ice, sods off turf. None on sand or snow.
- A few dust puffs behind the motion.

Its size is the slide's own force, not the thrower's tier: the mean of where its speed lies between 600 and 1,450 units a second and where its length lies between 3.5 and 8 fighter heights gives a level from 2 to 3, read in the same arrays as a throw's tier. So the weakest knock back is a tier-2 throw's earth (40 pieces a second, pile 0.3 fighter heights) and the strongest is the 23 December film's (62 and 0.4).

Earth never covers a fighter standing in it: camera-side pieces hide a third of the body at most, and the rest pass behind.

## Every fighter slot

Before this, the piles, clods, standing slabs and torn lips served the first four fighter slots only, so a beaten enemy in a Pile-On, who flies in a slot past them, got none. Now every slot is served, on any part of the body.

- A pack body throws half a fighter's pieces, pile and dust (`pack_share`). Its slabs are a fighter's.
- The cap on thrown pieces stays 240, and on slabs 192. Over it, the pieces nearest the two players stay and the farthest go, oldest first among them. A sliding body's pile is not counted and is never dropped.
- With the dust trail on, the trail serves the first four slots, so a later slot keeps the plough's own puffs.
- Past slot four, a pile rides at its own computed front: Rendering keeps the ground's open edge for the first four.

## A slide with a trench size of its own

For Pile-On's forward finisher, which slides slowly and digs by tier and charge. When World's `WorldContact.sizedTrench` gives a size, the slabs stand at that trench's edge, are never thicker than it is deep, grow with its width (at most twice, `own_max`), die away to the stop, and the pile and clods spread to it.

## Into water

A body sliding along the ground that runs into water throws a splash where it goes in (`docs/design/the-skid.md` §10, SK-30): a skip's fan and tail at its speed. None where the match's own splash is on that spot. World's slowing comes later.

## Cost

Counted from the code, **not measured**; Performance reads the joined version.

| sliding at once, lying | thrown pieces a second, at most | pile lumps riding, at most |
|---|---|---|
| 4 (2 fighters, 2 pack) | about 190 | about 90 |
| 8 (2 fighters, 6 pack) | about 310 | about 150 |

A rolling body costs less: at most about 13 pieces and 3 puffs a strike, about 3 strikes a second, and no pile. So eight rolling is at most about 200 pieces a second.

Thrown pieces are held at 240 and drawn with the piles in two draw calls. The new per-tick work over 24 December is one pass over the pieces when they are over the cap, a water lookup per fighter and the roll rule per fighter. If the reading is over about 0.5 ms: fewer clods on the farther bodies first, then a limit on how many pack bodies are served at once.

## The furrow

Left as it is: under a slide on the feet, two lines 0.02 to 0.2 fighter heights deep by tier (`data/biomes/trench.json` `feet`, World's). Deeper costs no more work per slide, the same columns are dug. It does change the match's ground: every recorded reference match with a knock back moves, a body lands on different ground, and a deeper cut near a house counts against the house once small houses break when undermined.

## Checks

`render/vfx/tools/plough_check.gd`: `_feet_rows`, `_slot_rows`, `_join_rows`, `_roll_rows`.
