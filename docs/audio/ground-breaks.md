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

A crater plays **one break and one after**, however many layers it cuts:

- **The break is the deepest family the blow reaches**, if that layer is at least a quarter of the crater's depth: the news is that you hit rock.
- **The after is the family that makes up most of what is thrown up**, usually the top layers.

So turf over soil over sandstone, hit hard, is one stone boom and then earth clods raining, at two different moments. Sea ice over water is the ice break and the water after. The slide is its own event.

### By size of blow

| Blow (crater energy, first values) | Plays | Voices |
| :--- | :--- | --: |
| under 0.45 (as today) | nothing | 0 |
| 0.45 to 1.3: a stomp, a scuff | the top family's **hit** | 1 |
| 1.3 to 4: a slam, a body thrown in | **break** + **after** | 2 |
| over 4 | break + after + **deep** | 3 |

Inside a band, louder and lower with energy, as the crater sound scales now. **By kind of blow:** a stomp is the hit; a slam and a thrown body are the break (the body's own thud stays the fight's); a **beam's trench** is the beam's sound with the ground's hit every few columns and a slide where it pours. A trench across a river adds the fill. The trench is the least thought-through part.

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
| Game Design | the energy bands above, against their damage by blow and tier. |

## 8. To build it (after Orb's yes)

One park, off behind its own switch: the recipes into `audio/data/`, a `ground` mapper beside `AudioWorld` (material to family by its `sound` key, the layer rule, the size bands, the classes), its check, and a clip from a real match. It is small: data and one mapper.
