# spectator-cache-count: the "leak" in Orb's state is World's landmark cache, capped at one world

Netcode, 2026-12-21, on the EP's brief: which switch and which objects keep `spectator_check` 3,088 objects up in Orb's full state, and
whether a long LAN session grows with them.

## The finding

- **Not a leak, and it doesn't grow.** It is one world's building records, kept on purpose for the next match. The first match of a
  session leaves them; every later match replaces them instead of adding.
- **Which switch:** `landmark_swing` (Encounter's row; `data/director/swing.json` `landmark.enabled`).
  - On a world's first live tick, `DirSwing._warm` calls `WorldLandmarks.warm`.
  - Its cache copies the world's building gens: `_cGen = h.g.duplicate()` in `sim/world/landmarks.gd`.
  - The copy holds those records alive after the sim is disposed, until a different world is warmed.
  - World wrote this down already, in `WorldLandmarks.forget()`. `rollback_check` calls it before its own count for the same reason (b93d2d32b).
- **Which objects:** 3,055 of the 3,088 are those building gens. The other 33 are small capped caches (the field, the swing's reads, the
  planet memo, the fighter data). They are filled the same way with the switch off.
- **Measured** with a scratch probe that plays duels as `spectator_check` does, on main bd0cd1e41 in Orb's full state. After each
  match, it counts objects and walks every top-level `static var` of the game's scripts:

| Run | After match 1 | Each later match |
|---|---|---|
| 8 straight duels, seeds 1 to 8 | +3,087 objects | +0 (one +3: the store index, capped at 17 states) |
| 4 matches through two loopback sessions and a spectator (three sims a match, as a LAN game with a spectator) | +3,088 | +0 (one +9: the same index) |
| `landmark_swing` off, 2 duels | +32 | +0 |

- **Memory.** `WorldLandmarks.forget()` after the matches frees 3,055 objects and 6.5 MB. That is the most it holds, whatever the
  number of matches.
- **The other caches are capped too.** Planets keep at most 7, fields 3, and the store index clears past 16 states. A long LAN session on
  several planets stays within those caps.

## The fix (Netcode's checks only; the game is unchanged)

One patch, `spectator-cache-count.patch`, cut on main bd0cd1e41. 0 CR bytes (counted with node). `git -c core.autocrlf=false apply` on
HEAD's two files gives the gated files byte for byte. It is independent of the snapshot-cuts park (no shared file), so they land in
either order.

- `net/tools/spectator_check.gd` (+18):
  - Before its object count it clears World's process caches, as `rollback_check`'s `_worldCaches` does: the calm turn's jobs and
    preparations, the planet memo, the landmarks cache and the bots' field.
  - It prints how many objects they held, so a cache that grows still shows in the log.
- `net/tools/desync_check.gd` (+1): `WorldLandmarks.forget()` beside its `WorldPlanet.forget()`, so an Orb's-state run doesn't trip on
  the same cache.

A real leak in a session, the sims or the spectator still fails the count: only World's capped caches are cleared.

No game change is proposed. Freeing the cache when a match's sim is disposed would save 6.5 MB between matches. It would cost World's
warm-up again on the next match of the same world, and it is World's code. Not for today's copy.

## Gate

Every run was headless, through `tools/godot-run.sh` with a fresh data folder, below normal priority, on main bd0cd1e41 with the patch.

| Run | Result |
|---|---|
| CI's 13 lines of the two checks, default state: `desync_check` (plain, `--ai-timers`, `field`, `kick`, `trial` on lan and on p120), each with its control where CI has one; `spectator_check` and its control | All exit 0, 0 script errors, PASS. Controls: 10, 10, 19, 2, 19 and 5 breaks caught, 0 missed. The spectator check's caches held 1 object; objects 1751 to 1778 |
| In Orb's full state (`node tools/orb-state.mjs`, 57 keys): `spectator_check` and its control | PASS (main: FAIL, `runs leak objects (3088 more)`). It prints `World's process caches held 3056 object(s) at the end`; objects 1751 to 1783. Control: 5 of 5 caught |
| In Orb's full state: `desync_check` and its control, `desync_check --setup=trial` | PASS; 10 of 10 caught; PASS |
| `node tools/content-screen.mjs --root <the copy>` | 0 hits |

The probe (`zz_leak.gd`) was a scratch script and is not in the patch.
