# roof-look (Camera, 2026-12-11): roof hits in the picture

Game Design's row (`docs/design/rulings-2026-12-11.md` section 1, "Camera's row"): roof hits inside the picture, at least 90%, read in the pile probe. Rendering's roof-row stills found the contact at or past the frame's bottom edge under the calm camera.

## The read (`pile_calm_check --roof`)

- **Set-up:** World's roof send and pack landing on, in memory (`WorldBrunt.setRoof` and `setPackLand`; the data files are untouched). The game's own one-player Pile-On, the gate pad, 60 s a run, seeds 1 and 1000 to 1020.
- **What counts:** a roof contact is the first `building_hit` on a house by a body carrying the roof mark, once a flight. It counts as inside if the contact (the body's x, the hit's height, the house's face depth) is in the player's picture on that tick.

| 22 runs, 28 roof contacts (41 roof sends) | Inside the picture |
| :--- | ---: |
| Calm camera, main | **1 (4%)** |
| Calm camera with the roof look (this park) | **9 (32%)** |
| Calm off (11 runs, 13 contacts) | 2 of 13 (15%) |

**Why it misses.** A roof send lands **1 to 23 body heights below the player** (median 10.8), and up to 23 aside. The fight hovers well above the town, and the roof rule has a minimum drop (`dropBh` 1) but no maximum. At the calm zoom, the picture shows about 3 body heights below the player's chest.

**What the camera can reach calmly:**
- Of the contacts at most 10 bh below and 10 aside, **9 of 10 are inside with the roof look**.
- Of the deeper or wider ones, **0 of 18** are inside.

Showing those deeper and wider contacts would take a zoom-out of 2 to 3 times, or a pan of more than a screen, inside the 0.3 to 0.5 s flight. That isn't calm.

## The fix: the roof look (behind pile-on-calm and World's roof switch)

When a seat's blow sends a pack body into a roof, World's `launch_depth` event gives the planned contact (x1, y1) and the flight time.
- From the send until 0.5 s after the contact, the calm camera keeps that point in its keep box, as it keeps a focus.
- Meanwhile the player's still box opens up and down to the keep box, so the picture eases down to the roof, holds the hole for half a second, then eases back.
- Where the point can't fit yet, the goal leans toward it as far as the player's box allows.
- The goal's pace term is held through the look and for a second after it, so the move is the follower's capped, critically damped approach.
  - My first try let the goal step 520 units in one tick and lurched 0.8 of a screen in 12 ticks.
  - Now a look takes about 0.4 s down and 0.8 s back.
- **The cost:** the player rises toward the top of the picture for about half a second.
  - The fastest pan from a send to 1 s after its contact is 7.3 screens a second, against 6.8 without the look over the same windows. The run's fastest elsewhere is 5.9.
  - The zoom moves at most 0.73 e-folds a second there, the calm follower's own cap with give (0.72).
- **Inert on main:** no roof send is made while `data/biomes/roof.json` is off, and the look acts only with the calm switch on, in a one-player Pile-On. `CamParams.POC_ROOF_LOOK` and the rig's `roof_look` turn it off.

| File | Change |
| :--- | :--- |
| `render/camera/split_rig.gd` | `_poc_roof_read` (reads `launch_depth`), the look's points in `_poc_keep_list`, `_poc_sy0` and `_poc_sy1` (the seats' box up and down), the lean where the boxes conflict, and the held pace term |
| `render/camera/camera_params.gd` | `POC_ROOF_LOOK` and `POC_ROOF_HOLD` (0.5 s) |
| `docs/camera/pile-on-camera.md` | a "Roof look" section |
| `render/camera/tests/pile_calm_check.gd` | `--roof` (11 runs; `--roof-wide` 22), `--roof-quick` (one run). A read, not in CI. Its row FAILs today, at 32% against the 90% line |

## For Game Design, Encounter and World (NEEDS FROM EP)

**The camera alone can't make 90%** without fast, wide moves. "A roof send is near and below, so it lands inside the picture without moving the camera" (section 1) doesn't hold: most roofs taken are 10 to 23 bh below. Levers that aren't mine:
1. **A maximum drop for a roof candidate** (World's roof.json, for example the roof at most 9 to 10 bh below the sender).
   - With the look, that makes about 9 of 10 hits inside.
   - It cuts roof sends: 18 of 28 here dropped further. That's against the band, which is already short.
2. **Keep the fight lower over the town** (the start's `startUpBh` 8, the pack lean). Then the roofs near the fight are the shallow ones.
3. **Re-judge the row:** the hole and the fall seen within the half-second hold rather than on the contact tick, or the line set for shallow sends only.

## Look gate

Not taken. This is a live-camera change behind World's roof switch and the calm switch, both off on main. A side-by-side on the web build, with roof, pack landing and calm on (Rendering's seed-1 scene), plus both flash modes, is owed before any Orb build turns it on.

## Checks

On main 0d11afa38 plus this patch (scratch tree, headless, isolated data, below-normal priority):
- `pile_calm_check` (the switches off, as CI runs it): **41 passed**, so the change is inert.
- `target_frame_check`: **36 passed**.
- `pile_calm_check --roof` on main's rig (11 runs): 1 of 13 (8%) with calm, 2 of 13 (15%) with calm off.
- `pile_calm_check --roof --roof-wide` (22 runs): 9 of 28 with the roof look, 1 of 28 without. Every contact is in `results.txt`, with its offset from the player.
- The two roof reads ran before a debug trace (`--roof-trace`, printing only) was removed from the test. The patch's code is otherwise the code that ran.

## Apply

    git -c core.autocrlf=false apply docs/camera/pending/roof-look/roof-look.patch
