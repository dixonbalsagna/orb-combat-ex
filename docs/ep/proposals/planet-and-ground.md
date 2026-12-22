# One planet that breaks like itself

The Executive Producer, 21 December 2026, night. Orb, going to sleep: "the thing I'm excited about is getting the terrain destruction and planet generation to coexist with a high level of detail, quality, and refinement."

**The goal, in one sentence:** make a planet with real mountains, rivers, coasts and climates, and wherever you hit it, it breaks the way that place would.

## Where it stands (read from main tonight)

| Piece | State |
| :--- | :--- |
| Craters, trenches and scorches as records on the planet; heaps too, by a trial row | In the game |
| Cracks by material (G1), depth on healthy ground (G2a), crater bands, cut-only craters | In Orb's state by trial rows, off on main |
| Grooves you can see into (G1c), slabs thrown up (G1d) | Researched and planned, not built |
| Climate | In the game |
| Ranges on plate edges, island arcs, rifts, bent coasts (`land.json` `b`), rivers (`rivers.json`) | Written, switched off |
| Orb's planet settings (the toy, 24 of them) | A toy; three dials exist in the game, off |
| Ground detail | The sim reads a lattice of 128 units, the first bake 512, so peaks and shores are rounded |
| **The two together** | **Nobody has designed it.** Damage was built on the smooth planet, and the richer planet was built before damage became records |

## The picture everyone aims at first

One place and one blow, close up: **a big crater in layered rock beside an older crater, with the layers lining up between them. Then the same spot from high above.** Every stream makes its part of that picture first. (Orb's stand-in, the same night.)

## What "coexist" means: ten tests

1. **It breaks like the place.** Rock splits into slabs and shows its layers, sand slumps, ice breaks into plates, mud and wet shores ooze, a forest floor tears. Nothing looks pasted on.
2. **The planet explains the damage.** A crater wall shows what lies under that spot, and the layers line up from one crater to the next. A hit on a ridge notches the ridge.
3. **Water joins in.** A crater on a river, a lake shore or a coast does something believable.
4. **It holds at every scale and tier.** From a stomp to a full-power crater, close up and from far away, with no visible change of shape in between.
5. **The planet remembers.** The scars show from the horizon and on the globe, and are there when you fly round and come back.
6. **It is the same on every PC,** in replays and through rollback, whatever the camera does.
7. **It runs well.** The time is budgeted before anything is built, on the development machine, and a lighter version exists.
8. **A street is ground too.** The worst crater Orb has seen was on a road, where the lane dashes zig-zagged. City paving breaks as paving, and its markings break with it.
9. **Each kind of ground behaves differently,** not only in colour: slabs, slump, plates. **The trench a skidding body leaves must look good on every ground:** that is what Orb meant on 19 December by "the slides need a lot of work, I have not seen a slide that I liked in game yet" (`world-gen-overhaul-plan.md` row 2.4: a raised edge, a heap at the far end, splits, a fan where the body stopped). It comes before hillsides. A slope that lets go is our own idea, a later extra. (Corrected the same night: this page first read "slide" as a landslide.) Trees fall or burn with the floor they stand on.
10. **The settings show in the break.** The same blow on the same spot of the same seed breaks differently on an ice age planet and on a warm one.

**Blows differ in kind, not only in size:** a stomp, a slam, a body thrown into the ground and a beam's trench leave four different marks. The water test to try first is a trench cut across a river.

## Rules that already stand

- **Rims:** a fresh crater has a raised rim of thrown-up ground, taller for a harder hit (Orb, 29 September: "round bowls with raised rims and ejecta" in the team's record). **Inside an old crater, the old floor is the new base level** (Orb, 18 December): a new blow digs down from there, raises no rim inside the old bowl and never fills the low side of a slope. (Corrected the same night: the first version of this page said a blow never raises ground at all, which was the Executive Producer's mistake.)
- Paint first, real pieces later, plus a cheap hybrid if it is sound (Orb, 18 December).
- What the ground shows depends on the place and what was done to it, never on the camera. No dissolves, fades or blur. Nothing is drawn over the fighters.
- Fights stay about the fighters: nobody's behaviour or win depends on destruction (ADR 0014).
- One seed and the same settings make the same planet everywhere. The simulation stays fixed-step and seeded.
- Numbers live in data. Every new piece has its own switch, off, and lands alone behind the look gate. No town on a landmark Legal bars.
- Turning the camera in a city already drops frames. Nothing here adds cost there until that is fixed.
- Each stream hands Orb one picture or one thing to press. The pages are for the team.
- **Orb's next copy comes first on the PC.** Nothing here changes what it carries.

## Who does what

| Stream | Owner | Tonight's deliverable |
| :--- | :--- | :--- |
| **1. The planet's bones** | World | `docs/world/planet-with-bones.md`: one source for what lies under any point (rock kind, layers, soil depth, wetness), made by the generator and read by damage; how plates, rivers and the toy's settings switch on together; the detail near a fight; the order of parks |
| **2. The breaking, tried out** | Research | `research/planet-ground/`: a lab in plain JavaScript that breaks each kind of ground on a generated patch, by tier, with measured rules |
| **3. The two toys joined** | Orb's stand-in | `prototype/planet-ground-toy/`: make a planet, pick a spot, hit it. Orb's eye on every rule before the game gets it |
| **4. Drawing it** | Rendering | Grooves and slabs (G1c, G1d) written to the planet's bones; layers in a crater wall; the plan for one ground from orbit to feet |
| **5. How it should look** | Art | `docs/art/broken-ground.md`: each kind of ground healthy, scuffed, broken and wrecked, in one style with the cel-shading brief |
| **6. What flies and settles** | VFX | Pieces, dust and splashes by material and tier, which agree with what lies on the ground afterwards |
| **7. The contract** | Simulation, with Netcode | The record's fields, limits, hash, rollback size and what a joining player needs |
| **8. Where they collide today** | QA | An audit from the code: every kind of ground against every kind of damage and every planet feature, with what goes wrong |
| **9. Time budget** | Performance | What each piece may cost, and how each is measured |
| **10. What it should mean in a fight** | Game Design | Damage by blow and tier for each kind of ground, and what the player should notice |
| **11. What it sounds like** | Audio | Break and settle sounds by material: which exist, which are missing |

**How the streams join:** World's "bones" page is the shared contract, so World sends its first cut within the hour and everyone else adjusts to it. Open questions come to the Executive Producer.

## After tonight

1. The stand-in's toy and Research's rules settle what is right to the eye.
2. World's parks go in one at a time, off, each with its checks: bones, plates, rivers, detail near the fight, then the settings.
3. Rendering's pieces follow each one, with pictures before and after.
4. Orb plays it as rows in a copy, and only then does it become the default.

## Today's faults, before new detail

QA read the code against the plan ([audit](../../qa/planet-ground-audit.md), 21 December: 79 findings, from reading only, nothing run yet). New rock, sand or ice on top of these would inherit them, so they're fixed in this order, each with QA's check:

| Order | Fault | Owner |
| --: | :-- | :-- |
| 1 | Only the 16 nearest craters are drawn as holes; the rest come and go with the camera. Likely part of Orb's "craters and slides need to have more permanence" | Rendering |
| 2 | A skid's trench is narrower than the ground's mesh, and one inside an older crater doesn't cut at all. Likely part of why Orb has never liked a slide | World (the cut), Rendering (drawing it at every distance) |
| 3 | What is still kept by strip place stays behind when the line turns: trees, water, slide lips | World, with Simulation |
| 4 | Any hole below sea level is sea water at once, and not drawn; and deep water doesn't slow a thrown body | World, Rendering |
| 5 | A standing building ignores the crater under it | Rendering, World |
| 6 | The game doesn't know it's in a town, so streets never crack. Bigger crack tables come first | World, Rendering, then Encounter |
| 7 | A level crater floor cuts hills and coasts into walls | World |

"Every ground digs the same hole" is the bones' own job (World's parks 1 and 2).
