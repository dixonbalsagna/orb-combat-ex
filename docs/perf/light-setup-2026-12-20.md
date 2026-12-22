# The Light setup: numbers, the first-start rule, the capped-30 budget (Performance and Platform, 2026-12-20)

For the EP, to brief Rendering, UI, Animation, Controls and Netcode. Decided by the EP on 2026-12-20: a Settings row **Performance: Auto / Standard / Light** (default Auto), and a one-time measured offer at first start. Light uses a fixed 1280x800 render size, stretched to the screen. This note is the numbers behind it. It comes from existing benches (`quality-range.md`, `rotation-drops-2026-12-19.md`, `half-second-spike-2026-12-18.md`) and the code as read on 2026-12-20; **nothing new was measured**, and every figure for the target class is an estimate. The target class is an integrated-graphics laptop (a thin-and-light one with integrated graphics, native Linux build, a screen of about 3 megapixels).

## Correction to my earlier estimate

My estimate for that class left out the second sim tick. Below 60 fps a frame runs two sim ticks, and the headless city numbers (12 to 13 ms a frame) were one tick a frame. On a processor 2.2 to 2.6 times slower the tick work doubles, which adds **about 2 to 7 ms** (section 3). So the city Pile-On there is about **22 to 28 fps**, not 26 to 32. A duel is unchanged within its error (about 45 to 65 fps).

## 1. What each lever buys

Built-in figures are from the web build at 720p on the built-in graphics (October, `quality-range.md`). The laptop figures are my estimates (graphics about 1 to 2 times the built-in graphics; processor 2.2 to 2.6 times slower than this PC).

| Lever (in Light) | Side | Measured | Estimate, integrated-graphics laptop |
|---|---|---|---|
| Fixed render size 1280x800 (1.0 megapixel) in place of about 3 | graphics | Built-in: 3.3 ms a megapixel, so a screen of about 3 megapixels costs about 6 ms more than 1.0 | 3 to 6 ms off the graphics side; **nothing off the processor side**, which is the limit in a city |
| Ground column stride x2 (134k triangles to 78k; Rendering to confirm what tile ground changed) | graphics | Built-in: median 8.4 to 6.8, p95 17.4 to 13.6 | 1 to 3 ms |
| VFX LOW held, animation `low` held (not `minimal`) | processor | x4 throttle, VFX LOW with animation `minimal`: 3 to 5 ms of 36 (about 10%); at x1 0.5 mean, 0.8 at p95. **Almost all of it is VFX's**: the animation solve is about 0.5 ms a frame here and `low` saves about 0.1 ms (Animation, `docs/animation/quality-setting.md`) | 2 to 3 ms, of which animation is about 0.1 |
| 30 fps cap | neither | no saving; steadier pacing | costs 2 to 7 ms (section 3) |
| Fewer drawn civilians (`CROWD_MAX`) | graphics | nothing measurable in October | none claimed |
| Cheaper animation for the pack's bodies only | processor | measured by Animation: no saving inside the noise (about 40 us) | none |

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
| City Pile-On (a tick there is 1.6 to 2.1 ms sim plus about 0.5 of effects and camera; see 3b) | | | +2 to 2.6 ms here, **+5 to 6 ms** on that class |

- **Rule for the owners:** Light's cost is measured with two ticks a frame, not one. A per-tick cost that is also paid per frame (in `fx`, `camera`, `vfx.consume`) counts twice, so a change that adds to a tick is worth double in Light.
- **Input.** A 30 fps cap reads input half as often. Controls to confirm it is fine for the stick and tap windows.
- **Rollback.** The sim rate stays 60 ticks a second whatever the draw rate, and the cap does not change rollback depth (Netcode). A rollback still costs time inside the frame: see the next section.
- **p99.** The spikes are unchanged by the cap: the calm turn's swap (57 to 61 ms native) is about 130 to 150 ms on that class. Light does not fix it; the swap must be cut at its source.

## 3b. Rollback online, at 30 fps (rewritten 2026-12-20 on Netcode's sitting)

**Which tick I used first, and the correction.** My table's 0.31 ms a tick is the October audit's plain AI match on a planet (a duel-sized scene), not a Pile-On. My first 3b used 0.7 to 1.0 ms for a Pile-On city, which was a guess from Netcode's earlier check (0.66 mean). The dense Pile-On's real tick is higher: Netcode measured **1.74 ms** in Orb's state (minimum of 101 samples, busy PC), and my own city Pile-On runs read **1.6 to 1.9 ms median a tick with one seat and 2.1 with two** (the rotation runs, still frames, headless; `t_sim` over ticks). The two agree. The 3b figures below use Netcode's sitting, not my guess.

**Netcode's Light sitting** (scratch, dense Pile-On, Orb's state; the laptop class taken at x2.5; per drawn frame at the cap, sim and netcode only, taken as complete: the saves and restores are inside it). Restore 0.74 ms, take 0.94 ms here. Saves stay every second tick: fewer saves cost more, since a re-run tick costs about two saves. A Light copy proposes **input delay 3** on links of about 80 ms and up (the EP's cap; not 4).

| Link | Sim and netcode a frame, mean | p95 | Frames with a rollback |
|---|---|---|---|
| Floor (two ticks, no rollback) | 8.7 ms | | none |
| 80 ms, delay 3 | 9.1 ms | 11 ms | 4% |
| 120 ms, delay 3 | 14 ms | 26 ms | 42% |

(Without the delay: 38.5% of frames at 80 ms and 61% at 120 ms, from Netcode's earlier run; the delay is what takes it to 4%, and at 120 ms to 42%.)

**Putting it into Light's frame.** Light's city frame of section 1, 32 to 35 ms, held one sim tick (1.74 ms here, about 4.2 on that class). Replace it with Netcode's per-frame figure and the non-sim part is about 28 to 31 ms:

| Light, dense city Pile-On, one seat, that class | Frame, mean | A slow frame (sim and netcode at its p95) | Held 30? |
|---|---|---|---|
| LAN (floor) | 37 to 40 ms (25 to 27 fps) | | no |
| 80 ms, delay 3 | 37 to 40 ms | 39 to 42 ms | no |
| 120 ms, delay 3 | 42 to 45 ms (22 to 24 fps) | 54 to 57 ms (18 fps) | no |

**With the six Pile-On rows on (13 bodies, 12,854 fields, +42%).** Netcode's answer (2026-12-20): the figures above, and the earlier take 0.94 and restore 0.74 ms, were at 9 bodies (no slots). At 13 bodies, here at the floor: take 1.28 ms (+46%), restore 0.99 ms (+32%), sim tick 1.82 ms (+18%); each body is about 955 fields (+0.10 ms a take, +0.06 a restore). On the laptop class (x2.5): take about 3.2, restore about 2.5. Delay 3 still wins and saves every second tick stay right. Folded into the table, at x2.5 and taking the sitting as 9 bodies: the two ticks cost +0.4 ms a frame, the one take a frame +0.85 (the take rises 0.34 ms here), a rollback's restore +0.6, and a re-run tick +18%.

| Light, dense city Pile-On, 13 bodies | Sim and netcode a frame, mean | Frame, mean | Slow frame (sim and netcode p95) | Held 30? |
|---|---|---|---|---|
| LAN (floor) | 9.1 to 10.0 ms | 37 to 41 ms | | no |
| 80 ms, delay 3 | 9.5 to 10.4 ms | 38 to 41 ms | 40 to 43 ms | no |
| 120 ms, delay 3 | 14.8 to 16 ms | 43 to 47 ms | 56 to 59 ms | no |

The 13 bodies add about 1 to 1.5 ms a frame to the 9-body table; the range is wide because I do not know whether the sitting's floor already held one take a frame (if it did, the add is the smaller one). **The verdict does not change.**

**Does Light hold 30 online?**
- **A dense city Pile-On: no, at any link, LAN included.** The two sim ticks a frame already cost 8.7 ms there, so Light's frame is about 37 to 40 ms before any rollback. With delay 3 the 80 ms link adds almost nothing (0.4 ms), and the 120 ms link adds 5 ms on the mean and about 17 at its p95. The cap and the two ticks, not the rollback, set the miss at 80 ms.
- **A duel: yes, with room.** Not measured: Netcode's sitting is the dense Pile-On. A duel's sim tick is about 0.3 to 0.6 ms (October audit, scaled for its smaller state), so its sim and netcode work is about 20 to 35% of the Pile-On figures: about 2 to 3 ms a frame at 80 ms and 3 to 5 at 120 ms, p95 under about 9. With a frame of about 14 to 20 ms before sim, that is about 15 to 24 ms, p95 under 30. **An estimate; a duel sitting from Netcode would settle it.**
- **A sparse stretch or a small town** sits between the two.

**What would help (not done):** a cheaper sim tick in a dense city is now the biggest single item, because it is paid twice a frame at 30 fps and again on every re-run: the six Pile-On rows alone make it 26 to 29% slower (Open, last item). After that, a shorter frame elsewhere; a lower frame target for a dense city cannot be reached by Light's levers (about 2 to 3 ms) alone.

## 4. Owners and order

| Step | Owner |
|---|---|
| This note, and the measurement of each lever's saving on the web build once the benches are done | Performance |
| `Engine.max_fps`, the fixed 1280x800 render size (viewport stretch), ground stride, civilian cut, the first-start probe | Rendering |
| Animation quality settable on its own (not a rider on VFX); Light holds `low`, because `minimal` costs the same and only drops the ragdoll (measured: `quality-setting.md`); `minimal` for far pack bodies saved nothing and was dropped | Animation |
| The Performance row, the one-time offer and its words (Legal for the wording) | UI |
| Input at 30 fps | Controls |
| The cap against rollback timing | Netcode |

## Open

- Native graphics time is not measured here (no Godot windows). The graphics side of the table is the web build on the built-in graphics, scaled.
- Tile ground may have changed what the ground stride saves; Rendering to say before the number is used.
- The engine's own 3D render scale in the native build is untested. It stays out of Light (EP: use the fixed render size).
- Encounter's finding (2026-12-20): with the six Pile-On rows on, the sim tick is 26 to 29% slower (13 fighters against 9), and +4 to 17% with 2 flight slots a seat; parked slots cost while parked. On a 1.74 ms dense tick that is about 0.45 ms here, about 1.1 ms a tick on the laptop class, so about 2.2 ms a Light frame (two ticks), and the same share on every re-run tick. Netcode's Light sitting (3b) was taken with whatever state Orb's state has; the rows are inside it if they were on. Worth about 2 to 3 ms in an online city on that class, the size of the VFX lever.
