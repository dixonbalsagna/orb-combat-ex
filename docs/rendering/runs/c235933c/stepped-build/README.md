# Stepped build (Rendering, 2026-12-20)

A match's picture used to be built whole in one frame once its planet was made. On a medium planet's first match that frame took 3.8 s headless, and a huge planet's took 1.5 s. The game stood still for that long, and a network join could outlast the link's patience (Orb's LAN test).

Now any match the game starts in its own frames is built a few steps a frame. This covers a planet that loads and a planet the menu made ahead while the player chose. The loading screen stays up with its bar full, and the sim is held until the last step. Only the boot's first match compiles the panes' programs at the end, as before. A tool that drives frames itself (`manual`) and the capture hook (`flashcap`) still have it built at once, so checks and clips are unchanged.

The heaviest step was the first refresh of every building (`PlanetView._bs_refresh`, 1.8 s on its own). It now visits the buildings in slices of `RenderLook.BUILD_SLICE_MS` (20 ms) a step. `refresh` is split into `_refresh_begin`, its visits and `_refresh_end`, and is unchanged for every other caller.

## Files

| File | Change |
|---|---|
| `render/core/main.gd` | `_step_load` and `start_match` queue `_match_built_steps()` when not manual and no capture hook; `_build_boot` (only the boot compiles), `_build_total`, `build_share()` |
| `render/core/planet_view.gd` | `refresh` split; `_bs_refresh` visits in slices (`_bsr`) |
| `render/core/look.gd` | `BUILD_SLICE_MS` 20 |
| `render/tools/pane_check.gd` | a row: a huge planet's match built in the game's own frames: at least 10 frames, the longest under 1 s, its share only going up, the sim held until the last step |

`apply.patch` is cut against the host-hooks park's tree (it shares `main.gd`). It also applies after the fallen-planet-point park (item 15).

`after-netcode-grant.patch` goes on after Netcode's `docs/net/pending/big-planet-link/grant-rendering-main.patch`. With it, `lan_build_progress()` is one figure that only rises, as Netcode asked: the planet's load from 0 to 0.8, then the build's steps done over those queued (`build_share()`) from 0.8 to 1, instead of a flat 1.0 while the panes are built. A bar that reached 100% and began again at 0 would read as the build starting over.

## Measured (headless, this PC, frame time while the match is built)

| | Whole (before) | Stepped |
|---|---|---|
| Medium planet, the first match | one frame of 3,830 ms | the build's longest 330 ms, over 85 frames |
| Huge planet | one frame of 1,505 ms | the build's longest 273 ms (pane_check's run: 47.6 ms, 45 frames) |

A medium planet still has one frame of about 3 s before the build. That is the sim's own load step (`host.load_step`, World and Simulation's), not the picture's.

## Gates

- Every render gate passes in Orb's state and on main's data. In Orb's state the exception is crater_still's edges at 14.44, which already fails on main in Orb's state; the gate-rows-orb park answers dev_keys' F6 row there.
- determinism passes in both states (default and `--intro`). horde_draw and pane_check pass, with the new row.
- CI's data job passes, and content-screen is clean.
- What the player sees in play is unchanged: the capture hook builds at once, as before. The loading screen stays up through the build instead of a frozen frame.
