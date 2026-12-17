# Parked: Audio's nine checks name the match they test (Tools' Pile-On default lint)

Audio, 2026-12-17. In Orb's state `data/fight/horde.json` is enabled, so a check whose setup does not name `"horde"` plays a Pile-On. `horde-default.patch` (d89bda423416, applies on 2b766c9b0, 0 CRLF) gives each of the nine a named match and takes them out of Tools' baseline (`tools/horde-default.json`, by Tools' grant; `node tools/lint-horde-default.mjs --write`: 203 to 194, the lint's self-test passes).

| Check | What it tests | Now |
| :--- | :--- | :--- |
| `brawl_check` | the brawl's cues, staged at fighters 0 and 1 | duel (`"horde": false`) |
| `carry_check`, `tug_check` | the beam struggle between fighters 0 and 1 | duel |
| `chunk_check` | the launch sound, staged at fighter 1 | duel |
| `scene_check` | wind and buildings from fighter 0's place; counts over seeded matches | duels |
| `sets_check` | the sound sets over seeded matches; `--setup=horde` makes them Pile-On | duels |
| `world_check` | beds and surfaces at fighter 0's place; the seeded match helper takes `horde` from a caller's setup, duel otherwise | duels |
| `babble_check` | the babble's plans for the roster's two fighters | duels |
| | "the sim is untouched" by babbling | **both**: a duel and a Pile-On (the babble reads the sim and writes none of it in either) |
| `warm_check` | everything a match plays has its sound ready | **both**: two duels and two Pile-Ons (Orb's build plays the second) |

## Runs (one Godot at a time, below normal)

All nine: 0 FAIL, 0 script errors, on main's data and in Orb's state (28 keys of 25 rows), 18 runs. The two new "both modes" rows pass (babble: duel and Pile-On hashes equal with and without babbling; warm: nothing a match plays renders on first use, in either).

The three CI already runs in Orb's state (brawl, carry, tug) now test the duel they were written for and not a Pile-On by accident. Before this they passed because they staged cues by slot, so they were testing neither on purpose.
