# Skids and tumbles by ground

Animation, 2026-12-21. Child of `feet-on-broken-ground.md` (its park 4). Paper only; nothing built or run. **Only the pose differs: how far and how fast a body slides stays the sim's, and nothing is written to it.**

## What a slide is

- A hard landing **skids**; below 600 units a second (8 body heights) the skid becomes a **tumble** of up to 1.2 seconds. A slower landing (under 900), or one on rubble, tumbles at once. Then the body lies, then gets up.
- The body reads `f.slide` (ground speed, both stages), `f.tumbleT` (0 or more while tumbling) and `WorldContact.lookAt(S, f.x)` as it goes, since one slide can cross two grounds. `land` events name only the coarse ground, so ice, snow and mud must come from `lookAt`.
- Ice brakes about a quarter as hard as sand, mud half as hard again as sand. Ice therefore gets the most screen time.
- **Gap (from the code, not seen in a run):** a skid that slows into a tumble sends no `land` event, so the tumble brace pose never starts and the flat skid pose is what gets rolled. Fix first, on our side (Simulation, 12-21: no new event; start the brace from `f.tumbleT`), after the next copy.

Ground to family: sand and ash are **sand**; ice (including the glaze a beam leaves) is **ice**; mud is **mud**; snow is **snow**; rock, paving, crust and frost are **rock**; rubble and shingle are **rubble**; soil, turf and leaf litter stay as today.

Speed words below: **fast** is over 1500, **middle** 600 to 1500, **slow** under 600 (the tumble).

## Sand: ploughing

- **Entry:** shoulders or heels dig in and the body folds a little around them. **Middle:** leaning back against it, heels buried, one arm trailing as a rudder; face first, chest down shoving a bank. **Stop:** one heavy half roll, limbs dragging, settling into the sand, not on it. **Recovery:** the get-up slips once.
- **Poses:** 1 new, `skid.sand.plough` (feet first, leaning back). Face first reuses `skid.front`, hips sunk. Stop reuses `gc.hold.brace_tumble` (weaker, so limbs stay loose) and `down.prone`.
- **Speed:** matters a lot. Fast leans furthest and sinks most; slow is just the heavy roll.
- **Player sees:** a low, short, braced line with the legs half hidden. It reads as resistance.

## Ice: gliding

- **Entry:** no dig; the body flattens and keeps going. **Middle:** low and wide, limbs out, turning a quarter turn so the chest swings toward the camera and back. **Stop:** one hand and a knee claw for grip; the tumble is drawn as a flat spin, not head over heels. **Recovery:** a foot shoots out once before the body stands.
- **Poses:** 2 new, `skid.ice.spread` and `skid.ice.catch`. Face first reuses `skid.front` with the arms spread.
- **Speed:** least in the middle of the glide (it should look helpless at any speed); it sets the turn rate. The catch comes only when slow.
- **Player sees:** a wide flat shape that turns and does not fold, then a scrabble. Unlike every other ground at a glance.

## Mud: grabbed

- **Entry:** a thud; the body sticks to the surface with no bounce in the pose. **Middle:** hand and knee dragging, head low, as if something holds them. **Stop:** as the speed runs out the body pitches forward over the stuck knee and ends hips up, hand sunk. It cannot stop early: the sim says where it stops. **Recovery:** heaves the hand free, then gets up heavy.
- **Poses:** 2 new, `skid.mud.stick` and `getup.mud.pull`. The pull sits inside today's get-up time; it adds none.
- **Speed:** little for the drag; the pitch forward happens only at slow speed.
- **Player sees:** a lumpy, hunched shape that does not roll, then a visible tug.
- A wetland is already `mud` in `lookAt`, so this needs no wetness number (that is only for making other ground muddy).

## Snow, rock, rubble

| Ground | Body | Poses | Speed | Player sees |
| :--- | :--- | :--- | :--- | :--- |
| Snow | sand's plough, sunk deeper, arms higher as if wading; the roll ends buried to the hips | none new | decides the shape, not the name: open ice-sheet snow slides about four times further than forest snow | a body half hidden behind its own bank |
| Rock | tight and guarded: chin tucked, forearms in, skipping off high points; the full roll is shown | reuses `skid.back`, `skid.front`, `slide.brake`, `gc.hold.brace_tumble` | fast adds more judder | a hard, jerky, rattling line |
| Rubble | tumbles from the start; each heap crossed jolts the hips and throws one limb | reuses `gc.hold.brace_tumble` and a short pulse of `gc.bounce.fold` | size of the jolt | an uneven bounce in time with the heaps |

Heaps come from `S.rubble`; the ground height does not include them, so the jolt is drawn from the reading alone.

**Poses in all: 5 new** (`skid.sand.plough`, `skid.ice.spread`, `skid.ice.catch`, `skid.mud.stick`, `getup.mud.pull`), shared by all fighters in the first version. Knock-back skids on the feet (`f.slideFeet`) keep today's poses in this version, apart from the sink.

## What exists, and what others supply

Today: `slide.brake` below 250 blending to `skid.back` or `skid.front` by 600; hips pitched to the slope; a ragdoll whip and fold on landing; the tumble brace; trenches already cut deeper or shallower by ground.

| Ground | VFX has | VFX adds | Audio has | Audio adds |
| :--- | :--- | :--- | :--- | :--- |
| All | clods and dust above speed 500 only | something for the slow tumble, where it now all but stops | a slide sound for grass, sand, snow, mud, rock, rubble, paving | |
| Sand | sand kind | a bank at the leading edge | sand | |
| Ice | nothing of its own | thin scrape lines and chips, no clods | nothing | an ice scrape and the claw's screech |
| Mud | mud kind | strings and a clot when the hand pulls free | mud | the suck of the pull |
| Snow | snow kind | a bow wave | snow | |
| Rock, rubble | rock kind | sparse sparks or chips at each jolt | rock, rubble | a knock per jolt |

## Numbers (`data/anim/skid_ground.json`, first guesses)

| Ground | Ground pose weight | Extra sink (units; body is 75) | Share of the roll shown | Special |
| :--- | ---: | ---: | ---: | :--- |
| sand | 0.85 | 3 | 0.7 | get-up slip 1 |
| ice | 0.9 | 0 | 0.2 | quarter turn 1.6 rad |
| mud | 0.85 | 3 | 0.15 | pull at under 300 speed |
| snow | 0.7 | 4 | 0.6 | uses sand's pose |
| rock | 0.3 | 0 | 1.0 | judder 0.08 rad |
| rubble | 0.3 | 0 | 1.0 | jolt 3 units |

Shared: fast 1500, slow 600; every ease at least 8 ticks (a tick is one sim step, 60 a second); crossing from one ground to another eases over the same. Holding back the roll uses the method the knocked-out body already uses to lie flat. Reduced motion halves turn, judder and jolt. Tools writes schema `anim.skid_ground/1` in the same commit.

## Switch and checks

Switch `RenderAnim.skid_ground`, turned on by `--skid-ground`, **off by default**.

1. Off: poses match today's exactly. On: the sim's state hash is unchanged (plain and with the intro).
2. Each family, on back, face down and feet first, fast and slow: differs visibly from today, and sand, ice and mud differ from each other at head, hand or foot.
3. No snap (head moves at most 3 units a tick beyond today's), including ground changes, skid to tumble, and tumble to lying.
4. Joint limits, no broken values; nothing sinks deeper than its row says.
5. Same slide, same pictures on replay; frames with no sim time passing change nothing.
6. Side-by-side clips per ground against the reference build (ADR 0010), judged at fighting distance.

## Order to build

1. The ground read, the switch, and the missing tumble brace (leave feet skids alone).
2. Ice: the biggest change from today and the longest on screen.
3. Sand, then snow and ash on the same pose.
4. Mud, with the pull.
5. Rock and rubble jolts.
6. Ask VFX and Audio once stills show each shape.

One limit: ice, snow and mud show only on worlds that carry the finer ground kinds; elsewhere the body gets sand, rock, rubble or today's.
