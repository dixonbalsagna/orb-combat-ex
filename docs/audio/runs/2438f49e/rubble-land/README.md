# Falling slabs make their sound (patch request, not applied)

VFX's big pieces already report each landing (`VfxMeet.landed`, one entry a piece, on the tick it lands). Audio's side already plays it (`AudioCues.rubble_land`, `scene_cues.json` `rubble`, checked by `scene_check`). **Nothing joins the two**, so the slabs are silent in the game.

[rubble-land.patch](rubble-land.patch) joins them. It edits two files that are not Audio's:

| File | Owner | Change |
| :-- | :-- | :-- |
| `render/core/sim_host.gd` | Rendering | after `vfx.consume(S, fx)` in `tick`, call a new `_hear_rubble()` |
| `render/vfx/meet_hit.gd` | VFX | each big piece keeps its building's strength class, and `landed` carries it as `cls` |

**The call**, once for each entry of `vfx.meet.landed` whose `tick` is `S.tick` (the event behind it is `building_hit` with outcome `through`; the landing comes 0.75 to 1.35 s later):

```gdscript
audio_cues.rubble_land(size, material, weight, x, y)
```

| Value | From |
| :-- | :-- |
| `size` (0 to 2) | the piece's length `p.size` (60 to 140 units): under 75 is 0, under 100 is 1, else 2 |
| `material` | the building's class `p.cls`: 0 `"timber"`, 1 `"concrete"`, 2 `"steel"` |
| `weight` (0 to 1) | `(p.size - 60) / 80`, held to 0..1 |
| `x`, `y` | `p.x`, `p.y`, where it lands |

- **Why the tick test:** a frozen tick (a hit-stop) does not step the pieces, so the list still holds the last tick's landings. Without the test they would sound again.
- **What you hear:** at most two landings a tick, quieter than and ranked under the building's own fall; it sounds on the tick after the landing.
- **Not covered:** the other fights in a two-against-two (their own effects hubs).
- **Presentation only:** nothing in the sim is read for writing, and no gameplay hash can move.

**State (22 December):** applies cleanly to `5673a940f` (proof/copy2). With it applied, at gate class: import, `scene_check`, `effects_check` and `host_check` pass. None of those three goes through the new call, so a probe drove a send through a row of towers with the game's own host (`SimHost.tick`): 40 pieces landed and 37 slab sounds were queued, which is every one the two-a-tick limit allows. All were the steel sound (tall towers); timber and concrete were not exercised. Not heard.
