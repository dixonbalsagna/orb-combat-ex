# The Light setup: numbers, the first-start rule, the capped-30 budget (Performance and Platform, 2026-12-20)

For the EP, to brief Rendering, UI, Animation, Controls and Netcode. Decided by the EP on 2026-12-20: a Settings row **Performance: Auto / Standard / Light** (default Auto), and a one-time measured offer at first start. Light uses a fixed 1280x800 render size, stretched to the screen. This note is the numbers behind it. It comes from existing benches (`quality-range.md`, `rotation-drops-2026-12-19.md`, `half-second-spike-2026-12-18.md`) and the code as read on 2026-12-20; **nothing new was measured**, and every figure for the target class is an estimate. The target class is an integrated-graphics laptop (a thin-and-light one with Intel integrated graphics, native Linux build, a screen of about 3 megapixels).

## Correction to my earlier estimate

My estimate for that class left out the second sim tick. Below 60 fps a frame runs two sim ticks, and the headless city numbers (12 to 13 ms a frame) were one tick a frame. On a processor 2.2 to 2.6 times slower the tick work doubles, which adds **about 2 to 7 ms** (section 3). So the city Pile-On there is about **22 to 28 fps**, not 26 to 32. A duel is unchanged within its error (about 45 to 65 fps).

## 1. What each lever buys

Radeon figures are from the web build at 720p on the built-in Radeon (October, `quality-range.md`). The laptop figures are my estimates (graphics about 1 to 2 times the Radeon; processor 2.2 to 2.6 times slower than this PC).

| Lever (in Light) | Side | Measured | Estimate, integrated-graphics laptop |
|---|---|---|---|
| Fixed render size 1280x800 (1.0 megapixel) in place of about 3 | graphics | Radeon: 3.3 ms a megapixel, so a screen of about 3 megapixels costs about 6 ms more than 1.0 | 3 to 6 ms off the graphics side; **nothing off the processor side**, which is the limit in a city |
| Ground column stride x2 (134k triangles to 78k; Rendering to confirm what tile ground changed) | graphics | Radeon: median 8.4 to 6.8, p95 17.4 to 13.6 | 1 to 3 ms |
| VFX LOW plus animation `minimal` held | processor | x4 throttle: 3 to 5 ms of 36 (about 10%); at x1 0.5 mean, 0.8 at p95 | 2 to 3 ms |
| 30 fps cap | neither | no saving; steadier pacing | costs 2 to 7 ms (section 3) |
| Fewer drawn civilians (`CROWD_MAX`) | graphics | nothing measurable in October | none claimed |
| Cheaper animation for the pack's bodies only | processor | not measured (the rigs were 0.74 ms mean for two fighters at x1, so five bodies are about 2.5 times that) | open: Animation to say |

**Not a lever:** the Pile-On pack size (`places` in `data/fight/horde.json`). It is a sim number, so it would change the fight and break online play.

**Reading the table.** In a dense city the frame is processor-bound, and the processor levers add up to about 2 to 3 ms there, against a gap of 5 to 12 ms to 33 ms. **Light alone is unlikely to hold 30 in a dense city on that class.** It makes a duel steady and gives the city a fair chance. The rotation savings (World's reads, Simulation's swing tick, Rendering's tile-ground work), about 3 to 6 ms on this PC while turning, remain the larger general gain.

## 2. The first-start rule

Goal: offer Light once, only to a player whose game is really running slowly. Never switch by itself.

1. **Where.** The first real scene with fighters in view (a match or Pile-On), never a menu or a loading screen.
2. **Warm-up.** Ignore the first 8 seconds of that scene. A cold integrated GPU reads 2 to 5 times slow at first, and shaders compile on first use (`quality-range.md` 2.4).
3. **Settled.** Do not read while the effects governor has stepped in the last 5 seconds. If it has dropped to LOW, the reading is at LOW, so the cost left is real.
4. **Read.** The median frame time over the next 10 seconds (at least 450 frames), skipping any single frame over 100 ms (a load or a first-use hitch).
5. **Offer.** If the median is **above 25 ms** (under 40 fps), show the choice once: "This computer is running the game slowly. Use the Light setup?" with Yes and Not now. Yes sets Performance to Light. Not now keeps Standard and does not ask again; the row stays in Settings.
6. **Auto shows what it did.** After a Yes the row reads "Light (chosen for you)".
7. **Re-read** only when the window or screen size changes by more than 25% in pixels, and only a Standard player is asked.
8. **Never inside a fight.** The offer waits for a quiet moment (between rounds or at the results).

Why 25 ms: Standard is built for 60, its governor drops effects below 42 fps, and a laptop at 30 is playing well (Orb's words, `quality-range.md` 3). Under 40 fps (25 ms) no effect level will bring it back to 60, so Light is the right offer.

**Test of the rule.** The web build in Tools' capture at 1280x720 with the CPU throttled x1, x2 and x4 should give "no offer" at x1 (median about 8 to 13 ms), a borderline at x2 and "offer" at x4 (about 30 ms). Headless Godot cannot test it (it draws nothing, and the harness's 64x64 viewport). To be built and run by Rendering and Tools once the offer exists.

## 3. The capped-30 budget

Budget: **33.3 ms** a frame. The cap is `Engine.max_fps = 30`. At a held 30 fps **every frame runs two sim ticks**, so the per-tick work doubles. From the budget table (native, this PC): the sim 0.31 ms a tick, fx and camera 0.48, view update 1.9 once a frame.

| | One tick a frame | Two ticks a frame | Extra |
|---|---|---|---|
| Duel (October, this PC) | 0.31 + 0.48 + 1.9 = 2.7 ms | 3.5 ms | +0.8 ms |
| The same on a processor 2.4 times slower | 6.5 ms | 8.4 ms | +1.9 ms |
| City Pile-On (rotation note: an extra tick is about 1 to 3 ms there) | | | +1 to 3 ms here, **+2 to 7 ms** on that class |

- **Rule for the owners:** Light's cost is measured with two ticks a frame, not one. A per-tick cost that is also paid per frame (in `fx`, `camera`, `vfx.consume`) counts twice, so a change that adds to a tick is worth double in Light.
- **Input.** A 30 fps cap reads input half as often. Controls to confirm it is fine for the stick and tap windows.
- **Rollback.** The sim rate stays 60 ticks a second whatever the draw rate. Netcode to confirm the cap does not touch rollback timing (the frame is only the draw).
- **p99.** The spikes are unchanged by the cap: the calm turn's swap (57 to 61 ms native) is about 130 to 150 ms on that class. Light does not fix it; the swap must be cut at its source.

## 4. Owners and order

| Step | Owner |
|---|---|
| This note, and the measurement of each lever's saving on the web build once the benches are done | Performance |
| `Engine.max_fps`, the fixed 1280x800 render size (viewport stretch), ground stride, civilian cut, the first-start probe | Rendering |
| Animation quality settable on its own (not a rider on VFX), and `minimal` for pack bodies only if it reads well | Animation |
| The Performance row, the one-time offer and its words (Legal for the wording) | UI |
| Input at 30 fps | Controls |
| The cap against rollback timing | Netcode |

## Open

- Native graphics time is not measured here (no Godot windows). The graphics side of the table is the web build on the Radeon, scaled.
- Tile ground may have changed what the ground stride saves; Rendering to say before the number is used.
- The engine's own 3D render scale in the native build is untested. It stays out of Light (EP: use the fixed render size).
