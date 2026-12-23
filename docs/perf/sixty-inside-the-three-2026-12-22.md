# Inside the three parts of the effects step (2026-12-22)

Performance and Platform. **Read from the code at `63b5e4214`; nothing run.** Every saving here is a guess, in ms a tick on [step 1](sixty-step1-2026-12-22.md)'s loaded-PC scale. Measure first, after the 26th. The scene: two-player Pile-On, one picture.

**The plainest waste is in Animation, not the camera rig.** The rig does a lot of work twice, but I found no one large item in it.

## 1. Camera rig (about 1.1 ms). Camera: `render/camera/split_rig.gd`

`step` runs the whole rig each tick: both panes' filters and zoom targets, the merged view, then the outputs for both.

| Done every tick | Could be | Guess |
| :-- | :-- | --: |
| Both panes' own work (`_update_cameras`, `_outputs`: follow filters, zoom target with a ground read, lag keep, pan cap, travel budget), with one picture up | **On a LAN in Pile-On the two panes are fed the same body** (`_roster`): work out one and copy it. On one screen, only while a split is wanted, which needs care at the opening | 0.2 to 0.35 |
| `_many_pane_tick`, both panes: sorts and sizes the pack. Its own comment says split view only; the code does not check | Only when a split is wanted | part of the above |
| Everything else: some forty features in turn (shots, angles, landscape, swing, incoming read, the frame record) | Unknown. Stage timers inside `step` are the first thing to do here | ? |

## 2. Animation reading the tick (about 0.65 ms). Animation: `render/anim/render_anim.gd`, `anim_fighter.gd`

| Done every tick | Could be | Guess |
| :-- | :-- | --: |
| `consume`, on a tick event, runs `on_tick` for **all 13 bodies**, away ones too: facing, wear, springs, follow-through, ragdoll. About 5.5 are in play | Only bodies in play. A returning body must start from rest (a reset for fresh bodies exists; check the other ways back) | 0.2 to 0.35 |
| Wear summed for each body (`_wound_read`) | When damage changes | under 0.02 |

## 3. VFX (0.9 to 1.3 ms). VFX: `render/vfx/vfx_hub.gd`, `debris.gd`

**Step 1 named this wrongly.** It is not only reading events: `consume` moves every effect forward one tick.

| Done every tick | Could be | Guess |
| :-- | :-- | --: |
| Each particle moved (up to 460), seen or not, twice in a two-tick frame | Once a drawn frame, by two ticks' time. The fall curve differs very slightly | 0.05 to 0.15, more in slow frames |
| Some thirty effect modules called in turn, each behind its own switch | Skip those holding nothing (I did not check which already return early) | 0.1 to 0.2 |
| The tick's event list walked a dozen times and more | Sorted by type once | about 0.05 |
| `_sync_vision` builds a text from every body to see if colours changed | On a settings change or a new body | under 0.03 |

## Together

About **0.6 to 1.1 ms a tick** if the guesses hold, the step staying well above its 0.6 budget. None is meant to change the look. That is part of the 1.5 to 2 ms the median needs, not all of it.

**Order after the 26th:** Animation's away bodies (small change, clear), then timers in the rig and in VFX's `_consume` before anyone mends either.
