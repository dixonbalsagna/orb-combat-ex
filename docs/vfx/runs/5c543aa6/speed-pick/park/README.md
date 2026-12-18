# Park: speed-pick (VFX, 2026-12-18)

Orb's playtest item 1, the rest of the stand-in's pick ("Speed you can see", `docs/ep/proposals/ground-speed-view-2026-12-16.md`): the body smeared along its flight with speed lines, a small burst at the contact, dust at the two ends, a hook for Rendering's cracked ground, and the top-speed flight lines, all behind a dial with three steps. The design and numbers are in `docs/vfx/speed-pick.md`. Cut on `4f60597c8`; both patches `git apply --check` clean on `fc56cc606` (none of their files changed between).

## What is in the park

| File | What |
|---|---|
| `apply.patch` | 7 files, VFX's own: `render/vfx/dash.gd`, `dash_view.gd`, `vfx_hub.gd`, `tools/effects_check.gd`, `tools/hash_check.gd`, `data/vfx/dash.json`, `tools/schemas/vfx-dash.schema.json` |
| `grant-dials.patch` | 5 files that are Tools' and need the EP's grant: `render/core/dev_dials.gd`, `data/dev/dials.json`, `tools/schemas/dev-dials.schema.json`, `render/tools/dev_keys_check.gd`, `tools/horde-default.json` |

`apply.patch` stands alone: without the grant the game is as it plays today (the full pick is off in the data; the dial is the only thing that turns it on) and the words `--dash=pick` / `?dash=pick` still give the full pick on a command line or a local page.

## The dial (the grant)

**Ctrl+F3, SPEED EFFECTS**, a sixth dial in Tools' file: step 1 off, **step 2 copies and tracers (where it starts: the game as it plays today)**, step 3 the full pick and the top-speed lines. Shift goes back. It calls `VfxHub.set_speed_pick(step)`; it is a view setting, so it does not flag the replay and the report's Settings line names it when moved (`dial_speed=3`). Ctrl+F3 was free (plain F3 stays the frame readout; Ctrl+F4 and Ctrl+F5 are the tilt dials). If another key is wanted it is one string in `dev_dials.gd` and the file.

## The full pick, as built

Behind the fighters, in the fighter's own colour, hard-edged, no fade, no blend, no full-screen effect, no marker; the real body is drawn whole by its own view on every frame.

- **Cross.** While a lunge or zip flies: the body's ten limb shapes swept back along the heading (as long as two ticks of travel, at most 2.5 body heights), four hard thin speed lines running with it (stepping on each tick), and the tracer that landed, pulled in after arrival.
- **Land.** A small burst at the contact: a thin ring and six short rays, two ticks, 0.9 body heights at most, held through a hit-stop. The sharp stop is the sim's.
- **Ground's answer at the two ends only.** Dust (VfxEarth's, the biome's colours) where the take-off or the contact is within a body height of the ground. Nothing along the path. `VfxDash.land_hook(x, ground_y, z, slot, kind)` is called when a move ends on the ground: **Rendering's cracked-ground step hangs on it**; nothing is bound today.
- **Top-speed lines (Orb's idea of 31 October)** are the flight lines, built and off: step 3 turns `flight_enabled` on, step 2 puts it back. Shown for a fighter near flat out with the stick held, so they do not overlap the lunge's own.
- **Left out, as the spec says:** the furrow along the whole path, the air ring, the kicked rubble.
- **Leave burst** (where he took off) is built and off (`burst_start` 0). It was part of the first reading, which failed (below); the copy at the take-off and its dust already mark where he left.

Each part also has its own switch (`smear`, `lines`, `burst`, `dust` in `data/vfx/dash.json`; `--dash=pick,-burst` leaves one out) so a flash reading can be traced to a part. That is how the burst was found (below).

## The look gate (ADR 0010)

Stills of step 2 against step 3 from the same tick of the same clip (so they differ only by the pick), in the git-ignored `docs/vfx/img/speed-pick/`: `noon-lunge-in-flight.png` (the smear and the lines appear behind a lunge in flight) and `noon-lunge-contact.png` (the burst at the contact). A vertical lunge with the full pick (the flight scene, frame 600) shows the copies, tracer, smear and four lines together. No dissolve, fade, blur or marker over a fighter: every piece is opaque, behind the fighter's plane, and goes in one step (the copies pop back to front as before).

## Flash (both modes; 960x540 full size and half size, one clip at a time, below normal priority, software rendered; Pile-On, planet 7, seed 1; general / area count, limit 2.5)

| Clip | Mode | Step 2 (as played) | Step 3 (full pick) |
|---|---|---|---|
| Pile-On noon | normal | 2.5 / 2.5 | 1.5 / 2 |
| Pile-On noon | Reduce flashing | not run | 2 / 2 |
| Pile-On night | normal | 1.5 / 1.5 | 1.5 / 1.5 |
| Pile-On night | Reduce flashing | not run | 1.5 / 1.5 |
| Two players (pileon2) night | normal | not run | 2 / 2 |
| Two players (pileon2) night | Reduce flashing | not run | 2 / 2 |
| Flight scene (seed 6) | normal | not run | 2 / 2 |
| Flight scene (seed 6) | Reduce flashing | not run | 1.5 / 2 |

Every clip is PASS at full and half size. **The first build of the pick failed**: noon normal read 3 / 4.5. Leaving one part out at a time: no smear 3 / 4.5, no lines 3 / 3.5, **no burst 2.5 / 2.5 PASS**. The burst (a ring of 1.4 body heights, eight rays, three ticks, at the take-off and the contact) was the cause. Dropping the take-off burst and shrinking the contact one (above) brought it to the table's numbers. Step 2's own noon normal reading on this HEAD is 2.5 / 2.5 (it was 1.5 / 1.5 when the trails were first cut; the game around it has changed since), so the pick's 1.5 / 2 is not a worse reading, but the two clips differ pixel for pixel and I have not claimed a cause for the gap.

## Checks

All on the scratch tree (HEAD `4f60597c8` plus both patches), one Godot job at a time, below normal priority, fresh run-data folders for the first effects runs; in Orb's state (`node tools/orb-state.mjs` on the copy) and in main's data.

| Check | Result |
|---|---|
| `effects_check` (about 1439 rows, with the new `_dash_full` rows) | passes in main's data and in Orb's state, 0 failed, 0 script errors |
| `determinism --intro --seeds=12345,4,2 --ticks=900` (Orb's state) | passed |
| `hash_check` default seeds, main's data | passed (0 differences; max trail strength 0.98) |
| `hash_check`, Orb's state | **0 differences in all 4 seeds x 7 runs, but it still ends FAILED on its "effects ran" test** (max trail strength 0.89, the test wants 0.99). It did this before my edit, as a Pile-On (strength 0.00): that is why Tools lists it. The edit names the duel (`horde` false) in the sim-alone run and the scene run, which is the item on the list; the strength test cannot be met by a duel in Orb's state either, so the check is for main's data as it was. Whether to keep it out of Orb's-state runs is the EP's call |
| `dev_keys_check` with the grant (Orb's state) | 76 rows, 0 failed (one new row: Ctrl+F3 steps 3, 1, 2; the hub's level 2, 0, 1; the replay's exactness untouched; the keys-off row names it) |
| `node tools/validate.js --self-test` and `node tools/validate.js` (with both patches) | 8640 data cases and 221 schemas ok; 356 files, 0 errors, 2 warnings |
| `lint-horde-default` (the horde-default list, hash_check taken out) | ok, 31 of 368 scripts miss, all in the baseline; its self-test ok (19) |
| `lint-determinism`, `ci-budgets-check`, `check-scripts-table --check` | ok |

Not run: `after_check`, `drawn_place_check`, `capsule_check` and the rest of the render gate set, which the EP runs (this park touches only the dash view and the hub's dust and dial calls; the sim is read only, and the hash row above proves the full pick writes nothing the sim hashes). `lint-city-ai.mjs`, which ci.yml names, is not in this tree.

## NEEDS FROM EP

- The grant (`grant-dials.patch`, Tools' five files) for the dial, and a second look at Ctrl+F3 as the key.
- **The braced landing pose is Animation's, not mine.** What the landing needs: for four ticks after a lunge or zip ends on the ground, the player's body holds a braced pose (weight low, knees bent, the leading arm out, the trailing leg back), then returns to what the sim says. The cue is `VfxDash.braced_ticks(slot)` (the ticks since the move ended, -1 when there is none): a read of the effects' own record, so the pose view can read it and nothing writes the sim.
- **"Body drawn stretched in flight" is a smear behind the body, not a stretch of the body.** Stretching the real body needs a scale along the heading in the fighter's own view (Rendering's fighter view and pane placement). If Orb wants the body itself stretched after trying step 3, that is one more ask, to Rendering.
- Rendering's cracked-ground step binds `VfxDash.land_hook` when it lands.

## Left open

- The Versus zip has no picture in Orb's settings (computer seats never zip); its rows are checked, not seen.
- The step-3 clips and stills are a first look for Orb's own eye; the numbers (smear length, line count, burst size) are all in `data/vfx/dash.json` `full`.
