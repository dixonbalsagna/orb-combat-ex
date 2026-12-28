# How each ground sounds when it breaks

Audio and Music, 21 December 2026. Stream 11 of [the planet-and-ground plan](../ep/proposals/planet-and-ground.md). Material names are World's ([the planet with bones](../world/planet-with-bones.md) 1.3). **Nothing here is in the game.** Recipes and four pairs of clips are in [pending/ground-breaks/](pending/ground-breaks/). **I cannot listen:** everything below is judged by measurement and spectrogram, and Orb's ear decides.

## 1. What exists today

| Where | What plays when the ground is hit |
| :--- | :--- |
| Every build | **One crater sound for every ground** (`impact.crater`). Measured here: heard centre 1,556 Hz with 36% above 2 kHz, the brightest thing in this comparison. |
| Built, parked off (`world_cues.json`, [biomes.md](biomes.md)) | A **hit** and a **slide** for eight grounds: grass, sand, snow, mud, water, rock, rubble, paving. A crater adds that ground's hit, low. |
| Built, parked off (water) | A hole **filling**, a table **seep**, a ring **wave**, a **hiss** on fire. |
| Buildings | Their own sounds; not part of this page. |

## 2. What is missing

| Missing | Today it plays |
| :--- | :--- |
| A **break** for any ground (the crater opening) | the one crater sound |
| **Pieces landing** and the **settle**, for any ground | nothing |
| **Ice** as itself | snow |
| **Forest floor** as itself | mud or grass |
| **Volcanic** ground, ash, frozen ground, gravel | rock, rock, snow, sand |
| **Layered rock** as against solid rock | rock |
| Water filling **sand, mud or ice** | the one fill |
| A **slope letting go** (World's `letGo`) | nothing |
| Trees falling or burning with their floor | not covered here; next |

## 3. Seven families

World's 24 materials, grouped by what the ear can tell apart (not by `breaks`: slabs and blocks sound alike, and two kinds of slump do). Each material names its family in its `sound` key; a small pitch shift gives the flavour and costs nothing.

| `sound` | Materials (pitch) | What it is |
| :--- | :--- | :--- |
| `stone` | granite, basalt (.92), schist (1.02), tuff (1.06), sandstone (1.08), limestone (1.05), shale (1.12), crust (.94), frozen ground (1.12), concrete, paving (1.08), fill (1.1), rubble (1.15) | one big crack and boom, then heavy blocks far apart |
| `earth` | soil, turf (1.05), litter (1.12) | a dull rip, then a patter of soft clods |
| `sand` | sand, gravel (1.15) | **no crack at all:** a soft whoomp and one long unbroken pour |
| `mud` | mud | a wet slap, then **rising gloops** and late plops |
| `powder` | snow, ash (.88) | a short muffled crunch and hush |
| `ice` | ice | **a snap, a deep hollow whump, falling chirps, then separate knocks with silence between** |
| `water` | water | a plunge, then the column falling back and drips |
| `none` | air | |

Each family is a **break** (`ground.break.*`) and an **after** (`ground.after.*`: the pieces and the settle). With them: a body hit for ice (the other six families have one already), a fill overlay for sand, mud and ice on the existing water fill, two slides for a slope letting go (stone, soft) and `ground.deep` for the biggest blows. 21 recipes.

**Where I am least sure:** sand against powder, and stone against earth, are the closest on paper. If they cannot be told apart, five families will do. The street and the forest floor are inside stone and earth; I have spare voices for both if either place should sound like itself.

## 4. One blow, through the layers: never three sounds

A crater plays **one break and one after**, however many layers it cuts (rules as Game Design's [ground that breaks](../design/ground-that-breaks.md) §1.8 has them):

- **Which ground speaks** (the hit and the break): the **hardest** layer that makes up at least **a tenth** of the depth. Hardest first: stone, ice, earth, sand, mud, powder (that order is mine). So a street cracks although soft soil lies under it, and a hit that only nicks the rock sounds like rock.
- **The after** is the family that makes up most of what is thrown up, usually the top layers.

So turf over soil over sandstone, hit hard, is one stone boom and then earth clods raining, at two different moments. Sea ice over water is the ice break and the water after. A slope letting go is its own event.

### By size of blow

The force is the crater event's energy.

| What happens | Plays | Voices |
| :--- | :--- | --: |
| A light blow near the ground | nothing of its own | 0 |
| A stomp or heavy blow, a blow on bare rock under force 5, a slam under force 1.3 | the ground's **hit** | 1 |
| Force 1.3 to 18: slams, launches, full-power hits at tiers 1 and 2 | **break** + **after** | 2 |
| Force 18 and over: full-power hits from tier 3, launches at tier 4, every signature, powering up from tier 3 | break + after + **deep** | 3 |
| A trench | **the long tear**, [§9](#9-the-long-tear) | 2 to 3, briefly 5 |
| A blow on ground that cannot get deeper | the same as on fresh ground, by the blow's own force | as above |

Inside a band, louder and lower with force, as the crater sound scales now. A trench across a river adds the fill.

## 5. Voice cost against the cap

The mixer has 16 voices; a new sound takes the weakest voice only if its priority is at least as high.

- **The break replaces the generic crater sound**, so a crater costs two voices where it costs one today, three for the biggest, however many layers it cuts.
- Class caps: break 2, after 2, deep 1, slide 1, the existing fill 3. Priority: break as the crater sound has now; **after 35**, so a fight sound takes its place first. Losing an "after" leaves the break whole.
- Memory: about 1.6 MB for all 21; a match needs only the families on its planet. Render time in the game is not measured yet.

## 6. Numbers

From the node renderer, a line-for-line port of `impact_synth.gd`: its heard centres for the sixteen existing ground sounds match the game's documented ones exactly.

| Crater (break + after) | Heard centre | Above 2 kHz | Loudest quarter second |
| :--- | --: | --: | --: |
| today's one sound | 1,556 Hz | 36% | -8.1 dB |
| stone | 316 | 0% | -10.7 |
| earth | 413 | 0.1% | -12.9 |
| sand | 567 | 0.1% | -13.4 |
| mud | 622 | 0.5% | -13.4 |
| powder | 401 | 0% | -13.0 |
| ice | 464 | 2.7% | -12.8 |
| water | 563 | 0.1% | -13.0 |

- The soft families carry +2 or +3 dB of their own and are still 2.5 to 5 dB under stone, and stone is 2.6 dB under today's. If the new ones read as weak, that is a number.
- **Sand against ice:** the pieces part of sand is silent in 36% of its slices, ice's in 87%; ice starts with a snap and sand with no edge at all.

### Four pairs for Orb

In [pending/ground-breaks/clips/](pending/ground-breaks/clips/), each A, a short gap, then B. Made by code written with AI.

1. **Sand, then ice.** Eyes shut: can you name each?
2. **Stone: today, then new.**
3. **Earth: today, then new.**
4. **A shallow hole in turf, then a deep one through to rock.** Does the second sound like you broke something underneath?

## 7. What the sound needs from others

| From | What |
| :--- | :--- |
| World | the material under a crater (`WorldBones.matAt`); until then the 14 look classes on the crater event cover most. An event when a slope lets go. |
| VFX | how long the pieces fly by size and tier, so "after" lands with them (0.12 s assumed, a guess). |
| Simulation | nothing new for the break: the crater event carries the place and energy. |
| Game Design | answered: the sizes above are theirs. |

## 8. To build it (after Orb's yes)

One park, off behind its own switch: the recipes into `audio/data/`, a `ground` mapper beside `AudioWorld` (material to family by its `sound` key, the layer rule, the size bands, the classes), its check, and a clip from a real match. It is small: data and one mapper.

## 9. The long tear

A body thrown into the ground and skidding, its trench opening as it passes ([Game Design](../design/ground-that-breaks.md) §1.9). Audio, 22 December. Proposed; nothing is in the game.

### What plays

| Part | When | What |
| :--- | :--- | :--- |
| **The touch** | where the body lands | the ground's hit, and its break (from force 18 by the table above; a tear worth hearing is that big). The loudest moment of the tear |
| **The bed** | from 40 ms after the touch, while it slides | **one loop** for the ground under the body, a low grinding drag. It fades in over 80 ms, so it never starts ahead of the touch |
| **The pieces** | one on each step of the shared list (below) | what that ground does (below), heard as the picture raises it |
| **The stop** | where the body stops | **the heap**: one low thud, on the same tick as the body's last impact |
| **The settle** | the next 0.8 s | the ground's **after**, then three last pieces, further apart and quieter |

### Following the speed

The speed `u` is the body's, against 3,600 units a second.

- **Bed level:** 12 dB x log10(u), held between u = 0.2 and 1.4 (about 3.6 dB a halving), so the drag stays under the last steps, and gone within 0.1 s of the stop.
- **Bed pitch:** 0.8 + 0.2 x u, never above 1.04. Slowing down, it sinks.
- **The steps are VFX's one list,** `VfxSkidSteps` ([ground-breaks](../vfx/ground-breaks.md), "The step"; parked in [skid-slabs](../vfx/pending/skid-slabs/README.md)). Audio calls `begin` at the touch and `advance` once a tick with the same numbers the picture does, so one entry is one slab and one sound. It counts distance, not time: 4 body heights apart at full speed, closing to 0.55 of that, never under 6 ticks, at most 24, the first a full spacing after the touch. I agree the formula and the skip.
- **On a step:** the crack on its tick and the thud 5 ticks (83 ms) later. Both are **one sound** with the gap built in, so a step costs one voice.
- **Big near the touch, small near the stop:** the pitch rises from 0.9 to 1.06 as the body slows, and the level falls 6 dB x log10(u), less than the bed, so the last ones are heard on their own.
- **It thins before the heap.** The last 4 body heights on rock (3 on soil) are only a thin furrow. That is where the speed share falls under 0.3 (0.25 on soil): from there the bed drops a further 10 dB and any step is 8 dB quieter, so the heap's thud arrives out of a near quiet.
- **A skid on the feet raises nothing,** so it plays no tear: today's skid sound stays.
- A skid lasts 0.5 to 2 s, longer on ice. The sound has no fixed length; it lasts as long as the body slides.

Loops with live level and pitch already exist (the wind, the holds), so the game needs no new machinery for this.

### From one ground to the next

The bed **cross-fades over the first 2 body heights** of the new ground (at least 0.1 s); the pieces change **at once**, so the first new piece marks the border. No second touch and no break at a border. Which ground speaks is the rule of §4. A trench that reaches rock under soil keeps the soil bed and **adds the rock's pieces** from there. Where water runs in, the existing fill plays; thin ice that opens adds the water's break.

| Ground family | Bed | Piece |
| :--- | :--- | :--- |
| stone | grind, with grit | the rock's own (below) |
| earth | soft drag, few knocks | clods dropping |
| sand, powder | a long hush, almost no knocks | none under 0.8 of the speed; then soft slumps |
| mud (wet soil) | a sucking drag that wobbles | wet flops with a rising gloop |
| ice | thin scrape, hollow underneath | a tick of a crack, then silence; at the stop, cracks running ahead and no heap |
| paving | scrape and gravel | slabs slapping down flat |

### What each of Art's eight rocks adds

The same stone bed; the **piece and its spacing** make the rock ([Art's sheet](../../art/concepts/broken-ground/rock-kinds.png)).

| Rock | Piece | Spacing (body heights) | Eyes shut |
| :--- | :--- | --: | :--- |
| Sea floor | a dull round pop through a skin of mud (the wet bed under it) | 3 | soft separate bumps |
| Lava field | no single snap: the bed is dense crunching clinker | - | walking on coke |
| Rift | **columns snapping one after another**: a hard short knock, each one pitched a step from the last, in a run of five | 2 | a quick, almost tuned run |
| Folded range | **a slab**: a crack as it lifts, then the heavier thud as it falls, 85 ms on | 4 | crack-thud, crack-thud |
| Worn range | thin sheets: three light flaps | 3 | a low clatter, like a stack sliding |
| Old high ground | one huge block with a long tail; the bed smoother and quieter | 10 | few and very big |
| Old sea bed | **stairs**: one even chunk, each lower than the last, back to the top after four | 4 | chunk, chunk, chunk, down |
| River and desert beds | a hard crack, then a soft pour, in turn | 3 | hard, soft, hard |

The planet has to say which rock it is; until it does, all eight play the folded range's slab. Only that one and wet soil are rendered.

### Not burying the voices or the next hit

- **Low.** Heard centre 421 Hz (folded range) and 471 Hz (wet soil), under 1% above 2 kHz. A voice and a light hit's edge sit above it.
- **Under the hits.** In the clips the loudest quarter second of the slide is 1 dB (the tier 3 throw) and 5 dB (wet) under its own touch; the bed alone is 6 to 8 dB under. Today's one crater sound is 5 dB louder than the throw's touch.
- **It gets out of the way:** a further 6 dB down for 150 ms under any hit, parry or spoken line, as the wind does.
- **It loses the voice first:** bed priority 30, pieces 32, under every fight sound. A hit that needs a voice takes it from the tear.

### Voices

One bed, and up to two pieces overlapping, while it slides; at the stop the heap and the after on top, so **up to 5 for a moment**. **At most 2 tears at once** (the two hardest); a third body gets only the ground's short slide sound. The pieces' cap is 2 for the whole match. The tear **replaces** today's skid sounds for that body, not on top of them.

### The clips

In [pending/ground-breaks/clips/](pending/ground-breaks/clips/). Made by code written with AI; **I have not heard them**.

**A tier 3 throw on the folded range** (throw-tier3-folded-range.wav), the one to put beside [Art's picture](../../art/concepts/broken-ground/throw-folded-range-whole.png): 32 body heights in 1.4 s, the top of Combat's measured 23 to 32 ([the throw](../combat/the-throw.md)); Art drew 39. It is the touch, then **8 slabs** at ticks 4, 13, 19, 25, 32, 40, 51 and 69 (one step was skipped for the 6-tick rule), then the heap at tick 83 and the settle. Heard centre 408 Hz. The touch is the loudest, the slide 1 dB under it and the heap 1 dB under it again. From tick 49 (the last 4 body heights) it thins, and in the last 0.15 s it is 17 dB under the thud that follows. It is a mock: the body's speed is the game's skid friction on level ground, with no bumps.

**The same throw on old high ground under snow** (throw-tier3-old-high-ground-snow.wav), for [Art's second picture](../../art/concepts/broken-ground/throw-old-high-ground-snow-whole.png). Same length and speed; the recipe differs, so that the two can be told apart with eyes shut:

| | Folded range | Old high ground under snow |
| :--- | :--- | :--- |
| The touch | rock and layers break at once | **snow first** (a soft whump), the rock 0.11 s later |
| Under the steps | a grind with grit | a soft hush of snow for the first 7 body heights, then a deep smooth rumble, **much quieter** |
| The steps | **8** slabs, 4 body heights apart: crack, thud | **3** huge blocks, 10 body heights apart: snow puffs off, the block breaks out, then **rolls** and lands again |
| The stop | the rubble heap | a lower heap with snow settling over it, then snow sliding off |

The two clips measure alike in pitch (heard centre 406 and 420 Hz); what tells them apart is the rhythm and the gaps. Whether that is enough is for an ear. In the game the planet does not yet say which rock it is, so this one is heard only when it does.

The two made before the shared list, both 45 body heights in 1.6 s:

1. **Folded range** (tear-1-folded-range.wav). Can you hear it slow down? Do the slabs read as slabs?
2. **Wet soil** (tear-2-wet-soil.wav). Is it wet, and is it loud enough? On a small speaker it is the weaker of the two.

Recipes and settings: pending/ground-breaks/tear-recipes.json. `node docs/audio/pending/ground-breaks/tear-source.js` remakes the throw clip and prints its numbers. The two older clips were made by that file as first committed.

**A rolling body** thuds and tears a small piece at each strike (the roll's start, then each half turn: VFX's rule, asked through my own `VfxPlough.RollStrikes`), softer the slower it is. Sand and snow get the thud only, water nothing. The scrape sits 6 dB lower while it rolls. Data `roll`; not listened to.

### A slide on the feet

A knock back that leaves the body standing made no sound of its own: the long skid on the feet played only a run of small punches (its friction wear), and the short carried one nothing. It now has a sound, **off** (`audio/data/tear_cues.json`, `feet.enabled`), with its own switch: it needs neither the step list nor the trench.

| Moment | Sound |
|---|---|
| The heels bite | one low piece: a slab's on stone and road, a clod on soil, mud and sand, a tick on ice |
| While moving | a heel scrape, gritty and low: one loop for hard ground, one for soft |
| Every 1.6 body heights | a clod or a torn piece, as VFX's pairs (nothing on sand, snow or water) |
| The stop of a fast one | one low thud |

Sized by speed: louder and a little higher when fast, thinner as the body slows. Under 500 units a second nothing starts. At most two at once, and a player's own slide takes the place of a pack body's. Friction wear makes no punch while it is heard. Levels are first values; nobody has listened.

The lying slide is the long tear above: it covers any body, two at a time. A player's own slide always gets one of the two: it takes a pack body's, which fades with no thud. A pack body with no place makes no punches from its friction wear, and one that gets a place late starts from where it is. The pack's free places go to the bodies nearest a player, and a slot the picture stands no slabs for has no cracks (VFX's `VfxPlough.slots`; the first four until that lands).

### Needed to build it

- A small addition to the synth: a recipe marked as a **loop** (rendered flat and folded onto itself).
- The body's speed and ground while it slides: read from the fighter, read only. Nothing asked of Simulation.
- From World: which rock the planet is, and the material at the trench's depth.
- From VFX: nothing new; the list is theirs and it serves. It goes in with `skid-slabs`, and the sound reads it whether or not the slabs are switched on.

The code is parked, off, in [pending/skid-tear/](pending/skid-tear/README.md).
