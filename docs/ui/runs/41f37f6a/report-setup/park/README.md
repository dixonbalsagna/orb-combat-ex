# report-setup: the report's Setup line says who is playing, and what is on screen

Orb's in-game report of 14 December (`docs/ep/reviews/orb-playtest-2026-12-14.md`) showed three oddities in one Setup line:

```
Setup: Grist (player, xbox) vs Loupe (computer) vs REFERENCE (computer) x7
       split screen; effects: cracks, embers
```

All three are faults in the report's code, not in the match. Found by running a real one-player Pile-On in the game's own scene (`runs/report-probe-before.txt`).

| Oddity | Cause | Fix |
| :--- | :--- | :--- |
| "REFERENCE" (x7: three places and four flight slots) | The pack's bodies are the training fighter's data id (`data/fight/horde.json`, "the training fighter until Art's weak-fighter body"). The HUD keeps any id it has no display name for. The report listed every body. | The report lists the players only. |
| "Loupe (computer)" | In a one-player Pile-On the second seat is parked out of sight and takes no part, but the report listed it as an opponent. | Not listed while that seat is out of the match. |
| "split screen" in one view | The report said "split screen" whenever the split's machinery was attached, which is every match. The panes were never apart: the split's `sep` read 0.00 all through the probe and in Orb's screenshots. | It says "split screen" only while the panes are apart. |

New Setup line in a Pile-On: `Pile-On, WAVE 3 OF 8: Grist (player, xbox); one view; effects: cracks, embers`. Two players: both named, comma between. A versus match is unchanged. The wave words are the banner's own (`prompt.horde_wave`, `prompt.horde_last`) and the mode's (`prompt.horde_label`): no new words. The saved match record's "setup" follows.

Does "REFERENCE" show on screen? No. Two matches of 3,600 ticks with Sound tags on, every string the HUD drew and every caption checked: never. (Display names, `UiData.display_name`, leave an unknown id as it is, by design: `hud_check` line "display names" asserts it.)

| Patch | sha1 | Owner |
| :--- | :--- | :--- |
| `report-setup.patch` | `14f77a8a1712` | UI: `ui/hud/ui_hud.gd` (`report_setup`, `split_open`), `ui/tools/hud_check.gd` (`_report_setup_rules`, five rows) |
| `grant-render-report-view.patch` | `70fe3bf040c8` | Rendering: `render/core/main.gd` `_feedback_context` (3 lines changed: builds the line through UI's `report_setup`, asks `split_open`) |

Apply both together. Both apply on main as it is and independently of `guide-fits` and `portrait-guide`. Without the grant the report is as it was (the new functions are unused). Checks: `hud_check` partial (the feedback rules and the new ones) 165 checks, 0 failed (`runs/hud-check-partial.txt`); the full `hud_check` has not been run on this patch alone.

## Not done

- The new rows cannot fail on main: `report_setup` does not exist there. The probe's before-output is the evidence.
- Not run in Orb's full state.
