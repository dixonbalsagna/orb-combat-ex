# crater-cut-only (World, 2026-12-18): craters only ever cut

The EP's go on [crater-new-base.md](../../crater-new-base.md): Orb's rule, "the old craters should be treated as the grounds new base level". Made on 6f939c19f with landmarks-cache (landed as a2a2f5a3d); applies on b74a73a41.

    git -c core.autocrlf=false apply docs/world/pending/crater-cut-only/crater-cut-only.patch

## The change

- **`data/biomes/craters.json` `globe.cutOnly`**, `false` on main. Schema: `tools/schemas/biomes-craters.schema.json` (optional boolean).
- **Trial row `crater_cut_only`** (`tools/trial-switches.json`): on in Orb's state. Plain words: "A crater on a slope no longer fills in its low side into a raised drum, and a blow inside an older crater digs down from it: craters only ever cut into the ground."
- **`sim/world/store.gd`** (with the switch on): the level floor is `min over craters of w x min(0, centre height - height here)`; a newer crater's rim is not laid inside an older bowl. Off: the old code, bit for bit.
- **Replays:** `WorldContact.dataHash` adds the switch when it is on, so a replay made with it can't play without it, and the other way round. Off, the hash is as before. No `replay.gd` change.
- **`sim/world/landmarks.gd`:** the switch joins the cache's stamp.
- A read, not a record: the store is the same on and off.

## Checked

- `crater_flatten_check`: 0 failed ([results.txt](results.txt)). The old rows run with the switch off, whatever the data says. A new block turns it on: no point stands higher than with no level floor; the floor is the lower of the hill and the centre's level; a second blow raises nothing and drops its middle by its own depth; no step where bowls and a trench meet; the picture's reads match the whole read; two peers agree; the data hash moves.
- `--negative-control`: 17 rows fail (the new block with the switch left off among them).
- **Main's data:** `parity.gd` passed. The data job's validators and lints pass on a shallow copy with the patch.
- **Orb's state with the row on:** `craters_check`, `crater_flatten_check`, `globe_check`, `field_crater_check`, `deepencheck`, `blockcheck`, `floor_check`, `landmarks_cache_check`: 0 failed.

## Look gate (Orb's state, one web build, the switch by a page word)

A posed camera over a slope on the default planet: a special crater at tick 30, a smaller blow into its uphill wall at tick 150.

- Stills, before | after: [slope crater](../../img/crater-cut-only/crater-normal-t00140.png) and [a crater inside it](../../img/crater-cut-only/crater-normal-t00300.png), Reduce flashing off; [140](../../img/crater-cut-only/crater-reduced-t00140.png) and [300](../../img/crater-cut-only/crater-reduced-t00300.png) with it on.
- **The clearest picture is the [ground's side profile](../../img/crater-cut-only/profile.png)** (grey before any blow, orange after the big one, blue after the small one). Now: the first blow raises ground by up to 757 and the second by up to 413. Switch on: what remains raised (175 and 134) is the ordinary rim on untouched ground.
- **Flash:** 300 ticks over both digs, both modes, before and after: the analyser counts nothing in any of the four.

## One red to know about: `crater_still_check` (Rendering's) in Orb's state

Its "edges" row (the worst move of a still crater's front at a swing's start and end, at most 12 px a frame) reads **14.4 on its seed with the row on, 9.3 without**. It is not the cut itself: the check plays a Pile-On, the ground changes the fight, and the number swings widely by fight. The same check with other match seeds, in Orb's state:

| Seed | 5 | 6 | 7 | 8 | 9 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| row on | 5.4 | 39.2 | 32.1 | 13.1 | 17.3 |
| row off | 6.9 | 34.5 | 24.3 | 13.1 | 21.3 |

**Seeds 6 to 9 fail the row without my change.** Rendering should see this: the swing edges are over the line in most fights in Orb's state today. CI runs the check on main's data, where the switch is off.

Scripts: [runs/crater-new-base/](../../runs/crater-new-base/) (the camera patch, the profile's data and plot).
