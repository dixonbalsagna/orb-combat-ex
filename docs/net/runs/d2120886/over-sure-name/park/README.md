# Parked: `NetLan.overSure()`, a public name for "the end stands"

Netcode, 2026-12-13, for Controls' `docs/controls/pending/ko-from-state/`. `over-sure-name.patch`, sha1 `1c782f716232`, cut on `d21208868`. One file, `net/lan.gd`.

`_overSure()` is now **`overSure()`**, with Netcode's own two uses changed to match. **The old name is gone.** The answer is the same. It also answers yes when there's no session left that could take an end back, where the old one would have failed.

## The old name has to go from Controls' patches too

The old name is in `grant-rendering-host.patch` (the host line), in a comment in `ko-from-state.patch`, and in their README. The host line becomes:

    hub.on_events(S.out.fx, S, lan == null or not SimCore.ended(S) or lan.overSure())

**No check catches the old name.** It's only called when a network match ends, through the game's own `SimHost`, which `lan_cards_check` replaces with a stand-in. Land this patch first or in the same push. Then `git grep _overSure -- "*.gd"` must find nothing.

## Runs

Records: `docs/net/runs/d2120886/over-sure-name/`. Scratch copy of `d21208868`, one Godot at a time, 0 script errors.

| Run | Result |
| :--- | :--- |
| `lan_check`'s rows for a taken-back end, on the new name | 0 failed |
| Two simulated PCs on the game's own `SimHost` and Controls' patches (new name), each player's guard toggled on | 12 of 12 |
| The same without Controls' patches | 6 fail, as they should |

The two-PC probe is what Controls' README lists as not run. With their patches:
- **A K.O. that's taken back:** it's drawn, both guards stay on through it, and no new guard press goes to the other PC.
- **The real K.O. after it:** both guards go.
- **A K.O. that's only in the corrected run:** both guards go, though that PC's game was told of none.
- The host and the joiner each took a turn as the PC that guessed, and the PCs agreed at every checkpoint.

The whole `lan_check` and `lan_cards_check` were not run again: this renames one function.

## Controls' two patches, read again: no objection

- **Letting nothing go on a guess is right.** A toggle put back would send a new guard or dodge press, and the other PC would play it as a real one.
- **The holds go a few ticks later than on one PC,** once the last press is in. Those ticks' inputs are sent and played on both PCs like any others, so nothing parts.

Two limits, neither worth holding it for:
- **2v2 together over a network:** a first K.O., with the match going on, lets the holds go at once even if it's a guess, as today. The line asks only whether the match's end is sure. Only the old `--lan-2v2-together` kit plays that.
- **A wrong result card** still lets toggled holds go, because opening any pause card does (`main.gd`, `release_all`). It takes 3 seconds of silence from the other PC.
