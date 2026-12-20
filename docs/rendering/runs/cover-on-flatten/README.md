# cover-on-flatten: the tile ground draws the level floor, and what stands on it follows

**RETIRED 2026-12-20: already on main** (`025bf57d7`).

Rendering, 2026-12-02. The EP's brief: World's crater-flatten-data (window 5) is blocked because cover floats over the levelled crater floor.

`cover-on-flatten.patch` (126 lines, sha1 01d19b4f) touches three files:
- `render/core/tile_field.gd`
- `render/core/tile_ground.gd`
- `render/core/ground_field.gd`

It applies on main 0e3db33d. It is golden-neutral (render only, the sim untouched), and with the switch off it changes nothing (see below).

## The fault is larger than the cover

With `craters.json` `globe.flatten` on, **the tile ground never drew the level floor**:
- The tiles bake the store's marks less the whole sum: `combine(parts) − parts[0]`, which leaves the grooves only.
- The vertex stage adds the bowls' profile only (`tile_bowls`).
- So the lift (`parts[0] − parts[3]`, World's level floor) was drawn nowhere except through the foreground clamp in front of the line (`_profile` reads `heightDelta`). That is why the near ground in World's AFTER looked levelled.

World's `WorldStore.parts` contract (GW1c store-parts, 45bfa1af) already says the tiles must carry the sum less the bowls; Rendering's marks-baked (6440e907, a day later) kept the old split.

Measured headless on main 45bc16b8 plus World's two diffs (planet 7, World's special crater at strip x 17,000; `runs/0e3db33d/cover-on-flatten.txt`):

| | main + World (switch on) | + this park |
| :--- | :--- | :--- |
| Drawn ground less the sim's, where the lift holds (690 of 896 points) | worst 313, mean 72 | worst 24.5, mean 1.5 |
| A fighter standing on the line across the bowl (feet_check's reading) | 36 of 46 stands over 8, worst 305 | 0 over 8, worst 0.0 |
| Cover kept, floating over 10 above the drawn ground | 21, worst 121 | 21, worst 45 |

Points away from the lift differ by up to 56 either way. That is the tiles' resolution against the sim's field, not this fault.

The cover row with this park matches main with the switch off (23 over 10, worst 48). The floor of 45 to 48 is main's own rule: cover stays in a dent up to 6 × WS deep.

## The change

1. **The tile bake** carries `combine(parts) − parts[3]`: the grooves, lips and, with the switch on, the level floor's lift.
2. **The readers that pair a tile with the store** take the same split:
   - the fighters' lift table (`_body_at`, `_stand_ground`: the sim's ground less the bowls);
   - the line's profile for the foreground rule (`_profile`: the tile plus the rest of the store, less the lift it already carries);
   - `GroundField.ground_at`, the same.
3. **What stands** (cover, trees, props): `_crater_slice` judges removal by the bowl's own cut (the store's height less the lift), exactly as with the switch off. What stays where the lift moved the ground is set on the drawn tile again. A shape the move puts in the sea goes, as at its first setting. The pass runs again once the rebakes a new mark asked for are done, so it reads the baked tiles.

## With the switch off it is the same

Heaps and merged marks aren't made yet ("nothing makes one yet", store.gd). So `parts[0]` and `parts[3]` are the same sums, added in the same order: bit for bit the same, and the lift is exactly 0.
- Every expression the park changes reduces to main's.
- The second pass is set only with the switch on.

The probe on main and on main + the park, switch off, printed the same 39 lines: its summaries over the 896 points and the line's rows.

## The look gate: World's low pair, retaken

World's recipe (`docs/world/runs/crater-flatten-on/pose/`), exactly:
- planet 12, the special crater dug at x 2,000 at tick 5, frozen at tick 305;
- the camera posed 120 above the sim's ground there, fighters hidden, HUD off;
- `capture.mjs still` at 240 s, rows 240 to 720.

Two builds on main 0e3db33d: World's tree (the code diff and their pose patch), and the same with this park. The switch goes on at the dig (`lvl=1`).

The pictures in `img/` have no fighters in them:

| Picture | BEFORE | AFTER |
| :--- | :--- | :--- |
| `gate-low.png`, `gate-low-normal.png` | World's AFTER, the switch on without this park: rocks, bushes, a boulder and two tall stalks hang in the air | the same tick with this park: the levelled bowl as the sim has it, nothing floating |
| `park-low.png`, `park-low-normal.png` | this park, the switch off | this park, the switch on |

43.4% of pixels differ in both modes of the gate pair.

**The AFTER looks very different, and that is World's geometry, now drawn.**
- The camera stands 120 above the floor at the bowl's centre.
- With the switch on, the bowl is cut from the centre's own ground everywhere inside it: about 440 deep at the middle, with its rim about 175 above that ground at 2,000 out.
- So from inside, the wall hides most of the city. World's own AFTER never showed this, because the lift wasn't drawn.
- A bowl dug on high ground now keeps that height as a ring wall. That is a look question for World and Orb, not one this park decides.

**The switch off, the two builds:** 260 and 129 of 614,400 pixels differ: a blade of cover, a small rock. That is run-to-run noise. World's build, taken twice, differed by 380, and its repeat against this park's by 449.
- A page still runs its tile fill and cover seating on the wall clock; only the capture hook steadies them.
- In the BEFORE halves above, the tall stalks stand differently in the two modes.

## Checked

Gates ran one Godot run at a time (the EP's cap), with a fresh data folder per gate run:
- **The switch on** (main 45bc16b8, World's two diffs and this park): all 25 render gates exit 0, the three feet checks included. effects_check exit 0. Import and web exports: 0 script errors.
- **The switch off** (main 42bc1882 and this park): all 25 render gates exit 0, the three feet checks included. validate and effects_check exit 0. The first 16 ran before the EP's quiet window, the other 9 after it, with a fresh data folder.

## Not in this park

- World's `parts()` is read as it is; nothing in `sim/` changes.
- Heaps and merged marks, once something makes them, will be carried by the tiles through the same split. Today they'd be drawn nowhere.
