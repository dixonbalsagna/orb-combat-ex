# Pile-On sends: distance rules

Combat, 2026-12-20, for Encounter's slice B (`docs/director/pending/np-b-juggle/`). Rows in `sends.json`.

## The answer

**Distance rules, and the speed is derived from it.** Under the juggle's 600 gravity, the speed column flew a light 17 bh, a medium 35 and a heavy 55. Those arcs run 104 to 153 ticks, longer than the 45-tick window, and a medium or heavy alone took the whole 150-tick cap. That isn't a juggle. The distances (1, 2 and 3 bh) are what the ruling meant. The pop and the hops already derive their speed from a distance with the same formula.

## The rows

| | Distance | Rise | Speed (derived) | Top of the arc | Flight on flat ground |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Light | 1 bh | 60° (was 35°) | 228 | 0.43 bh | 40 ticks |
| Medium | 2 bh | 42° (was 35°) | 301 | 0.45 bh | 41 ticks |
| Heavy | 3 bh | 30° (was 25°) | 395 | 0.43 bh | 40 ticks |
| Stick up | the weight's speed | 75° (was 60°) | as the weight | 0.54, 0.94, 1.62 bh | 45, 59, 77 ticks |
| Stick down | the weight's speed | −45° | as the weight | | |

- **Why the rises changed.** With distance ruling, GD's 35° light would skim 0.18 bh high, and the hang would slow it to 0.65 pace. That's the flat slide in Encounter's measure. The new rises make each plain send fill the hang's 40 ticks at real pace, inside the 45-tick window, at the highest lift the window allows (under 0.6 gravity a send that lands inside 45 ticks peaks at about 0.56 bh). So a light pops it up and along, and a heavy drives it further and flatter.
- **Stick up moves to 75°.** A light now rises at 60°, so an up strike at 60° would change nothing. At 75° it goes up, higher by weight. Its top comes at 22, 29 or 38 ticks, inside the window. A medium or heavy up strike that nobody follows lands after the window and opens the ground window.
- **Re-hits shrink the distance:** the nth catch after the break flies bh × 0.85^(n−1), so the first catch flies the full send and the sixth 0.44 of it (GD-confirmed reading).

## For Encounter

- `horde.gd`: derive `sp` from `t.bh` and the weight's rise (as the pop does). A stick strike turns that speed. A catch derives from `t.bh × rehitMul^n`, with `n` the catches so far.
- The current line `t.speed × rehitMul^(n+1)` sends the first catch at 0.85, and T40 checks for that. By the reading GD confirmed, the first catch is ×1.
- **T40 and its test:** a light sent on flat ground lands 1 bh away (±0.05) in 40 ticks, and the speeds come from the derivation, not `send.light.speed`.
- **The grant patches:** `grant-horde-data.patch` takes the rows above and drops `speed`. `grant-tools-horde-schema.patch` `jugSend` requires `bh` and `riseDeg` only. The `_juggle` note reads "send: bh, riseDeg; speed derived".

## What follows from it

- **Walls.** Every juggle send is now 150 to 400 a second, under the 1,500 line. A building face or a 30° slope rebounds it at 0.6, at most two in a row: the pinball. §3's line "a heavy's send is over the 1,500 line" now holds only for the heavy break, the planner's launch, which hasn't changed. A juggled body crosses the line only by falling about 25 bh.
- **The tumble.** `SPIN_AT` (1800, "a heavy's send") in `sim/core/juggle.gd` now puts every send at about 9 to 10 radians a second. A heavy and a light tumble alike unless Simulation moves it near 400.
- **Longer pinballs** stay inside the window only if they fly flatter: 5 bh at about 20°. That's the lever if Orb wants bodies to travel further.
