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

## 3. The set

Sorted by World's `breaks`, so a new material needs a row, not a sound.

| `breaks` | Materials | Voice (`ground.break.*`, `ground.after.*`) | What tells it apart |
| :--- | :--- | :--- | :--- |
| blocks | granite, basalt, tuff | `rock` | one big crack and boom, then a few heavy blocks far apart |
| slabs | sandstone, limestone, shale, schist | `strata` | **three cracks in a row, each lower**, then slabs slapping flat |
| slabs | paving, road base, concrete, rubble | `city` | two cracks and dense grit, slabs, gravel trickle |
| plates | lava crust | `crust` | crack, long rumble, a vent's hiss, dry plate clacks |
| plates | frozen ground | `frost` | two hard dull cracks, three plates dropped |
| shards | ice | `ice` | **snap, deep hollow whump, falling chirps, then separate knocks with silence between** |
| slump | sand | `sand` | **no crack at all:** a soft whoomp and one long unbroken pour |
| slump | gravel | `gravel` | the pour, full of stones |
| ooze | mud, wet soil | `mud` | wet slap, then **rising gloops**, late plops |
| tear | litter | `litter` | wooden snaps in a quick run, leaf crackle, leaves settling |
| tear | soil, turf | `soil` | a dull rip and many soft clods |
| powder | snow | `snow` | a muffled crunch and hush |
| powder | ash | `ash` | the softest: a low push and a long settle |
| (water) | water | `water` | plunge, then the column falling back and drips |

Also: three new body hits (`ground.hit.ice`, `.litter`, `.crust`), three fill overlays (`ground.fill.sand`, `.mud`, `.ice`) that sit on the existing fill, two slides for a slope letting go (`ground.slide.rock`, `.soft`), and `ground.deep` for the biggest blows. Hot ground meeting water keeps the existing hiss. 37 recipes.

### By size of blow

| Blow (crater energy, first values) | Plays | Voices |
| :--- | :--- | --: |
| under 0.45 (as today) | nothing | 0 |
| 0.45 to 1.3: a stomp, a scuff | the ground's **hit** | 1 |
| 1.3 to 4: a slam, a body thrown in | **break** + **after** (pieces and settle) | 2 |
| over 4 | break + after + **deep** | 3 |

Inside a band, louder and lower with energy, as the crater sound scales now. **By kind of blow:** a stomp is the hit; a slam and a thrown body are the break (the body's own thud stays the fight's); a **beam's trench** is the beam's sound with the ground's hit every few columns and the slide recipe where it pours. A trench across a river adds the fill. The trench is the least thought-through part.

## 4. Voice cost against the cap

The mixer has 16 voices; a new sound takes the weakest voice only if its priority is at least as high.

- **The break replaces the generic crater sound**, so a crater costs one more voice than today (two), three for the biggest. Pieces and settle are **one** recipe, so they cost one place, not two.
- Class caps: break 2, after 2, deep 1, slide 1, the existing fill 3. Priority: break as the crater sound has now; **after 35**, so a fight sound takes its place first. Losing an "after" leaves the break whole.
- Memory: about 2.8 MB if every recipe is rendered; a match needs only the grounds on its planet (warm those). Render time in the game is not measured yet.

## 5. Numbers

From the node renderer, a line-for-line port of `impact_synth.gd`: its heard centres for the sixteen existing ground sounds match the game's documented ones exactly. Limits used: heard centre under 700 Hz, little above 2 kHz.

| Crater, whole (break + after) | Heard centre | Above 2 kHz |
| :--- | --: | --: |
| today's one sound | 1,556 Hz | 36% |
| the new set, all fourteen grounds | 339 to 620 Hz | 0 to 2.7% (ice highest) |

- **Loudness:** in the pairs the new craters are 2 to 4 dB under today's by their loudest quarter second (rock -11.5, city -10.4, today -8.1). If they read as weak, that is one gain number.
- **Sand against ice:** the pieces part of sand is silent in 36% of its slices, ice's in 87%; ice starts with a snap and sand with no edge at all. On paper they cannot be confused.
- **The ones I expect to be close:** snow and ash (both powder, on purpose); soil and city by colour (they differ in grit and rhythm).

## 6. Four pairs for Orb

In [pending/ground-breaks/clips/](pending/ground-breaks/clips/), each A, a short gap, then B. Made by code written with AI.

1. **Sand, then ice.** Eyes shut: can you name each?
2. **Rock: today, then new.**
3. **City street: today, then new.**
4. **Wet ground, then forest floor.**

## 7. What the sound needs from others

| From | What |
| :--- | :--- |
| World | the material under a crater (`WorldBones.matAt`); until then the 14 look classes on the crater event cover most. An event when a slope lets go. |
| VFX | how long the pieces fly by size and tier, so "after" lands with them (0.12 s assumed, a guess). |
| Simulation | nothing new for the break: the crater event carries the place and energy. |
| Game Design | the energy bands above, against their damage by blow and tier. |

## 8. To build it (after Orb's yes)

One park, off behind its own switch: the recipes into `audio/data/`, a `ground` mapper beside `AudioWorld` (material to voice by `breaks`, the size bands, the classes), its check, and a clip from a real match. It is small: data and one mapper.
