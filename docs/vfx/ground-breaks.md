# What flies and what settles (stream 6 of one planet that breaks like itself)

VFX, 21 December 2026. The plan: docs/ep/proposals/planet-and-ground.md. **Status: design written; a first cut of the code is parked off (docs/vfx/pending/ground-breaks/) and has not been seen on screen. Every number here is a first value to judge by eye, not a ruling.** Built from what is in main: the 14 ground classes and their ejecta names (`sim/world/ground.gd`, `data/biomes/craters.json`), the damage records (`S.store`), and Research's slab plan (docs/research/ground-hybrids-2026-12-18.md, H1).

Sizes are in "BH" of 125 units, the figure the building pieces use. World's and Game Design's pages count a fighter as 75 units: 1 BH here is about 1.7 of theirs.

## Five rules

1. **The blow throws what then lies there.** Every large and middle piece that flies comes down and stays, in the pose the record says. Nothing swaps one object for another.
2. **A few big ones.** Big pieces are few, fall with weight, turn slowly and stop on a face. Small chips are there to make the big ones read big.
3. **Nothing fades, nothing pops.** A chip ends by sinking into the ground. Dust ends by shrinking and settling.
4. **Nothing stands in front of the fighters' line** (Camera's rule, docs/camera/broken-ground.md). Slabs, blocks and tipped plates go behind the line or to the sides, propped ones included. Anything in front lies nearly flat: 0.03 of height for each 1 of depth, as the ground cracks do. A piece in flight may cross in front only if it is small and gone quickly. Keyed to the sim's line, never to the camera. (The parked code puts nothing in front at all.)
5. **The place decides, the blow shapes it.** Class and colour come from what lies under the point; size and count from tier; direction from the blow.

## One seeded list (agreed with Rendering before either is built)

A pure function, no state:

`list(match seed, record, class, tier) -> pieces`; `pose(piece, age) -> transform`

- **Input** is the sim's record (kind, place, radius, depth, energy, time) and the ground class and tones at the place. Never an event, the camera or the quality setting.
- **Each piece:** where it left from, where it lies, size on three axes, shape, resting tilt, top colour (the ground it was), side colour (what lies under it), delay and flight time.
- **The numbers come from an integer hash of seed, record and piece number,** so the list is the same on every PC, in replays, after rollback, and when you fly round the planet and come back (the record persists; its age is just large).
- **`pose` with an age past landing is the resting pose.** So flight and rest are one object in one list.
- **Proposed owner: one view draws both** (VFX's, beside the crack sets, as Research's plan has it), so there is no handover to get wrong. Rendering supplies the ground's colours at a point and the seating height. If Rendering would rather draw the resting ones, it calls the same function and takes over at the landing age; both read `S.T`.
- **Seating:** the piece's x and z are fixed; its height is the sim's ground there, sunk 10 to 20 units. A later crater that reaches a piece's place takes it (it is under that blast when it goes).
- **A course turn** that brings the band over a lying piece: it tips flat and sinks into the ground over half a second, during the rest, rather than popping off.
- **Records, not events, build the list.** Events (`crater`, `slide`, `scorch`, `land`) only start the dust.

## Keyed by World's materials

World's contract (docs/world/planet-with-bones.md section 1) names 24 materials, and each says how it comes apart (`breaks`) and which of today's 14 looks it wears (`look`). The pieces are chosen by `breaks` for their motion and by material for their colour (Art's row). **Until the bones are live, the look stands in:** each of the 14 rows below carries one of the eight words.

| `breaks` | Materials | Pieces | Looks that stand in today |
|---|---|---|---|
| slabs | paving, concrete | flat slabs that tip and slap down | paving |
| blocks | sandstone, limestone, granite, basalt | chunks parted along beds, one turn, dead stop | rock |
| plates | frozen ground, crust | wide thin sheets | frost, crust |
| shards | ice, shale, schist | thin sharp pieces, fast spin, a short skid | ice |
| slump | fill, rubble, soil, sand, gravel, tuff | low clods that squash; sand and gravel throw none | soil, rubble, sand, shingle |
| ooze | water, mud | gobs that splat flat | mud |
| tear | turf, litter | flaps that fold over once | turf, litter |
| powder | air, ash, snow | dust, with soft lumps in snow only | snow, ash |

**Wet and frost decide mud against dust:** where the column's `wet` is high, a slumping ground breaks as ooze (gobs, dark spray, no dust cloud); where the blow is inside its `frost` depth, it breaks as plates (frozen clods) with thin pale dust.

## By kind of ground

Big-piece counts are by tier (below). Sizes are the longest side. "Thin" is thickness over length.

| Ground (class) | Big pieces | How they tumble and stop | Dust or spray | What is left |
|---|---|---|---|---|
| **Bare rock** (rock) | blocks, 0.7 to 1.8 BH, thick 0.6 | slow (1 to 2 rad/s), one quarter turn onto a face, dead stop | grey, 1.5 BH, 1.2 s | blocks leaning on each other |
| **Layered rock** (rock, with strata) | slabs, 1.0 to 2.2 BH, thin 0.3 | slow, land flat or propped | tan-grey, 1.5 BH, 1.2 s | slabs whose broken sides carry the layer bands of the crater wall |
| **Street** (paving) | road slabs, 0.8 to 1.6 BH, thin 0.12 | one flip, slap down flat or propped on the rim | pale grey, 2 BH, 1.5 s | slabs with the lane paint still on top |
| **Heap** (rubble) | none of its own | | grey-brown, 2 BH, 1.5 s | middle lumps only, mixed |
| **Plains** (soil) | clods, 0.4 to 0.9 BH | short arc, squash a third on landing, no roll | brown, 1.2 BH, 1.0 s | rounded clods |
| **Grass** (turf) | flaps, 0.8 to 1.5 BH, thin 0.12 | flop over once | brown, low, 0.8 s | flaps, green up or brown up |
| **Forest floor** (litter) | torn flaps and clods, 0.4 to 1.0 BH, plus roots 1 BH long and thin | flaps flop, roots cartwheel once | brown dust and leaves that flutter down over 2 s | clods, roots; trees lean (World's) |
| **Sand** | none | | a low wide fan, 2 BH, 1.0 s; grains fall fast | nothing lying: the crater slumps and refills |
| **Shingle** | none | | pebble spray, 1.5 BH, 0.8 s | pebbles in a ring |
| **Snow** | soft blocks from tier 3, 0.5 to 0.9 BH | slow, sink a third on landing | a white ring rolling outward, 2.5 BH, 2 s | soft lumps |
| **Frozen ground** (frost) | frozen clods and rim plates, 0.5 to 1.2 BH | heavy, little roll | grey-white, 1 BH, 1 s | plates stood up round the rim |
| **Ice** (ice) | plates, 0.8 to 2.0 BH, thin 0.15 | faster spin, land and skid 0.5 to 2 BH, then stop | fine white glitter, 1 BH, 0.8 s | plates; open water where it broke through |
| **Wet soil, mud** (mud) | gobs, 0.3 to 0.9 BH | no tumble after landing: splat into flat discs | dark spray, 1 BH, 0.6 s | flat gobs; the crater fills |
| **Volcanic crust** (crust) | plates, 0.8 to 1.8 BH, thin 0.2 | heavy, one tip, dead stop | dark smoke with a few embers, 2 BH, 2 s | dark plates, the broken edges glowing while the crater does (8 s), no flashing |
| **Ash** (ash) | a few cinders only | | a soft grey column, 3.5 BH, 3 s | a smooth ash-covered bowl |
| **Water** (not a ground class) | none | | a column and a ring, as the water effects have it; spray lands as ripples | the water closes over |

## By blow and tier

| Blow | Share of a crater's pieces | Shape of the throw |
|---|---|---|
| Crater (a signature, a finisher) | 1 | a ring, longest along the blow |
| Slam (a body driven into the ground) | 0.45 | forward fan, the way the body was going |
| Skid or furrow | 0.3 for every 500 units | to both sides of the line, low |
| Beam trench | 0.3 for every 500 units | to both sides, thrown out square to the beam; crust and scorch colours |
| Shot blast | 0.2 | small ring, middle and small only |
| Stomp, power-up | 0.1 | chips and dust; rocks lift rather than fly (Orb's note) |

| Tier | Big | Middle | Chips (flight only) | Size |
|---|---|---|---|---|
| 1 | 0 | 4 | 12 | 0.6 |
| 2 | 3 | 8 | 20 | 0.8 |
| 3 | 6 | 16 | 32 | 1.0 |
| 4 | 10 | 26 | 48 | 1.3 |

Big pieces come from the table's sizes; middle pieces are a third of them; chips a tenth. Flight 0.5 to 1.4 s, gravity 1000 units/s² (heavy: the same as the building pieces), with the spin easing into the resting tilt over the last third so the landing is exact. Trench across a river: the pieces on the wet side are gobs or plates by their own class, and the water effects take the channel.

## A slope that lets go

Orb, 19 December: "I have not seen a slide that I liked". The plan's answer here: a slide is **heavy things moving together, then stopping**, not a spray.

- **When:** a blow lands where the ground across it falls more than about 25 degrees. No new record is needed: the list reads the slope at build time, and the downhill half of the pieces run instead of flying.
- **The order:** the biggest blocks go first and lead, the middle ones follow in the next 0.4 s, chips pour between them. Blocks do not all start together.
- **The motion:** each stays on the ground the whole way (its height is the sim's ground), turning over once or twice end on end, slower as it goes, and stops where the slope eases or against a block already stopped. Path and stopping place are worked out when the list is built, so it is the same on every PC.
- **The dust:** one low skirt running just behind the leading block, in the ground's colour, no taller than a block. It never hides the leaders.
- **What is left:** the bare scar above (the crater's own paint) and the blocks banked at the foot.
- **By ground:** rock and strata slide as blocks; soil and turf as flaps and clods that crumple; snow as soft lumps with a white skirt; sand does not throw blocks, its crater edge runs as grains; scree (shingle) as a pebble sheet.

## A skid that tears a trench (the first milestone)

What flies, the picture half of the throw. A first version is built and parked, off: [pending/skid-slabs](pending/skid-slabs/README.md) (one plate shape for every ground, one spacing; the per-rock table below is still design). The trench itself (scoop, narrowing floor, raised edges, the heap at the stop) is Game Design's, [ground-that-breaks.md](../design/ground-that-breaks.md) section 1.9; the sound is Audio's, [ground-breaks.md](../audio/ground-breaks.md) section 9. **In this section a body height is the game's 75 units.**

### The step, one list for eye and ear

Something comes up **every 4 body heights of slide** on the folded range, and on each other ground at Audio's own spacing (table below). The list is worked out from the body's path by distance, not by time: `step = base x (0.55 + 0.45 x u)`, where `u` is speed against 3,600 units a second, so steps close to a little over half as the body slows. A step less than 90 ms (5 to 6 ticks) after the last is skipped, **by picture and sound alike**. Sound and picture should read the one list; the numbers in it are Audio's to change.

### One step on the folded range

| Tick after the body passes | What |
|---|---|
| 0 | A bent slab cracks loose from the **far** wall and hinges up, leaning forward, the way of the slide |
| 0 to 5 | It stands up past its rest, its bed bands showing |
| 5 (Audio's thud, 85 ms on) | It drops to a lean of about 30 degrees and **stops dead**: one puff at its foot |
| then | It stays. It is the edge of the trench now |

On the **near** side the same step slides out one flat plate, no higher than 0.03 for each 1 of depth (Camera's rule). So Game Design's "a pair about every 4" is a standing slab behind and a flat plate in front, never two walls. A slab rises **behind** the body, never ahead of it. Every third step also throws one loose lump forward and back from the line, down within about 40 ticks.

### What each ground throws

| Ground | Base step | At the far edge | Loose |
|---|---:|---|---|
| Sea floor | 3 | a round pillow heaves out and sits half sunk | a skin of mud, splatting flat |
| Lava field | none | no slabs: a low ragged ridge of clinker the whole way | small sharp bits, thick and short-lived; no new glow |
| Rift | 2 | a column snaps off short and tips forward; runs of five, each a little taller | short stumps rolling once |
| Folded range | 4 | the bent slab above | curved wedges |
| Worn range | 3 | three thin sheets flap up and land as one slanted stack, all leaning one way | flakes |
| Old high ground | 10 | one huge block, rolls a quarter turn and stops. Few and very big | nearly none |
| Old sea bed | 4 | one flat square-edged slab, each set a step lower than the last, back to the top after four | thin square chips |
| River and desert beds | 3 | a red block tips; next step a sheet of sand pours off the wall; in turn | grit |
| Rock not yet named by the planet | 4 | the folded range's, as Audio does | |
| Wet soil | 4 | a thick lip of turned mud that slumps | gobs that splat flat; dark, **no dust** |
| Dry soil | 4 | torn flaps of turf rolled over, soil showing | clods |
| Sand | 4 | a smooth raised lip | nothing below 0.8 of speed 3,600, then soft slumps |
| Ice | 4 | thin shards flicked up and lying | at the stop, cracks running ahead and **no heap** |
| Paving | 4 | slabs tip and slap down flat | tarmac lumps |

Colours are Art's ([rock-kinds.json](../../art/concepts/broken-ground/rock-kinds.json)); the slabs' bands are the same height-and-distance pattern as the cut wall, so they look torn from it.

### The bow of dust

A low wedge at the body's leading edge, **behind it in depth**, never in front:
- Height at most 0.35 of a body height; its nose 1 body height ahead; longer with speed, gone when the body is slow (`u` under 0.15).
- The ground's **shadow and mid** tones, never its light one: the fighters stay the brightest thing.
- A few grit bits spray up and forward over it. None on mud or ice.
- What it leaves behind is one thin line of haze along the far edge, gone as dust is today (70 to 145 ticks). It never covers the trench's floor, which is the thing to see.
- Reduced mode: half the puffs, no grit.

### The try that fails (the proud slide, [slide-performance.md](../animation/slide-performance.md))

Keyed to speed, as Animation's beats are, so both play the same story on a short slide or a long one.

| Animation's beat | What flies |
|---|---|
| Stands up into the slide, one hand out (2,500) | Two boot scrapes, straight and short, and a small fan of grit off each heel |
| **A crest takes a heel; pitches over** | The crest **breaks off**: one wedge, half a body height, kicked forward and up behind the body, turning once. This is the one piece that says "that failed" |
| Down on a hip and elbow (2,000) | A second small scoop and a flat puff |
| Legs swung round, fingers clawing (1,400) | Four thin scratch lines from the fingers and a short furrow from the braced boot, with a small heap growing ahead of it. **The pieces get smaller from here**: the body is winning |
| Upright, riding it out (250) | A last trickle of grit at the boots |

The heavy slide's punched fist throws one burst of chips where it skips out; the reckless one's two dug heels throw two divots and a high thin fan as the body flips. Neither needs a new piece.

### What lies there afterwards

Part of the ground: nothing sinks, fades or is tidied away until the ground itself is changed again.
- **Far edge:** the standing slabs at their steps, all leaning the way of the slide.
- **Near edge:** flat plates only.
- **Floor:** scrape lines; loose pieces few at the start, bigger and closer together toward the end.
- **The stop:** a heap shoved against the blunt end, about half the trench's depth (Game Design), 8 to 12 pieces, biggest at the bottom; a short fan past it. It builds as the body arrives, on the tick of the last impact. The body lies against it, in front of it, never under it.
- **The test is Game Design's:** cover either half and the way the body went still reads.

At tier 3 (usual length 30 body heights of 75 units, longest 44) that is 7 to 11 steps: about 8 slabs, 8 plates, 25 loose pieces and a heap, well inside the ground's budget.

### What it needs

- **World:** the trench's path, width and depth **as the body goes**. The cut arrives late today (only once the body is well past); the slabs can't wait for it.
- **Rendering:** the slabs that stay are its lying slabs, from this list.
- **Audio:** agree the step formula and the 90 ms skip, or give a better one.
- **Animation:** the beats' speeds per slide style, as data.
- **Not settled:** a skid with no trench (short ones in a real fight) gets scrapes and dust only, no slabs.

## When the pieces fly and settle (for Audio)

In ticks (60 a second) from the blow, computed from the parked data's own ranges; a big or middle piece "down" is at rest. Crater radius from docs/design/ground-that-breaks.md, at half power on soil. A tier-1 blow has no big pieces.

| Tier (crater radius on soil, body heights) | Breaks | First piece down | Most down (9 in 10) | All still |
|---|---|---|---|---|
| 1 (5.4) | slabs, blocks | 33 | 46 | 60 |
| 1 (5.4) | plates, shards | 30 | 42 | 55 |
| 1 (5.4) | tear, powder | 27 | 38 | 51 |
| 1 (5.4) | slump | 24 | 34 | 46 |
| 1 (5.4) | ooze | 21 | 30 | 41 |
| 2 (7.5) | slabs, blocks | 35 | 67 | 79 |
| 2 (7.5) | plates, shards | 32 | 61 | 72 |
| 2 (7.5) | tear, powder | 29 | 54 | 65 |
| 2 (7.5) | slump | 26 | 48 | 58 |
| 2 (7.5) | ooze | 23 | 42 | 52 |
| 3 (10.5) | slabs, blocks | 36 | 73 | 88 |
| 3 (10.5) | plates, shards | 33 | 66 | 81 |
| 3 (10.5) | tear, powder | 30 | 59 | 73 |
| 3 (10.5) | slump | 26 | 52 | 66 |
| 3 (10.5) | ooze | 23 | 45 | 58 |
| 4 (14.6) | slabs, blocks | 42 | 89 | 107 |
| 4 (14.6) | plates, shards | 37 | 80 | 97 |
| 4 (14.6) | tear, powder | 34 | 72 | 87 |
| 4 (14.6) | slump | 30 | 63 | 78 |
| 4 (14.6) | ooze | 26 | 55 | 68 |

Chips are in the air for the same span, lie 36 ticks and sink over 30. Dust outlives the pieces: 70 to 145 ticks. Skids, trenches and shots throw fewer pieces with the same times. A slide (not built): the first block starts at 0, the last by 25, all still by about 60 to 150 with the slope's length.

## The worst case and what gives way

A full-power crater in a city beside water with four fighters on screen: say four tier-4 craters in view.

| | Per crater | Four | Cost |
|---|---|---|---|
| Lying pieces (big and middle) | 36 | 144 | built once per record; no CPU after landing; 2 meshes (angular, round), so **2 more draw calls a pane** |
| Chips in flight | 48 | 192 | from the effects pool (460 bits) |
| Dust and spray | about 40 puffs | 160 | same pool (240 puffs) |
| Per tick while flying | | under 200 pieces moved | estimate 0.2 ms; not measured |

**The honest limit:** effects and camera are already over their per-tick budget, draw calls already peak above 250 of a 300 limit, and turning in a city already drops frames (docs/perf/budgets.md). Nothing here is turned on in a city until Performance has measured it.

**Gives way, first to last:** chips; spray drops; dust puffs (fewer, not shorter); middle pieces of the oldest craters; middle pieces of new ones. **Big pieces never give way**, and they are the same pieces on every setting. The order goes by the records' age, never by what the camera sees.

**The lighter version** (web test build, Low, Performance): big pieces and half the middle ones, no chips, a third of the dust.

## The one picture first

A big crater in layered rock beside an older one. VFX's part: slabs heaved from the new bowl whose sides carry the same layer bands as both walls, a few propped against the old crater's far rim, the older crater's own slabs still lying, some of them taken by the new blast.

## Code, and what it needs from others

- `render/vfx/ground_pieces.gd` (the pure list and pose), `render/vfx/ground_break_view.gd` (two instanced meshes), `data/vfx/ground-breaks.json` and its schema. Switch `enabled`, off. While on, the chunk ejecta that `earth.gd` and `blast.gd` throw for craters stands down; their dust stays.
- **Rendering:** the list's owner (above); a function for the ground's colour at a point, top and under; the seating height.
- **World:** the "bones" page's kind under a point and its layer colours by depth; which classes a strata rock reports.
- **Simulation:** the record's `mat` field filled (it is 0 today), or the class read from the place when the record is new, so an old record keeps the class it broke.
- **Performance:** a figure for lying pieces and for draw calls, before anything is turned on.
