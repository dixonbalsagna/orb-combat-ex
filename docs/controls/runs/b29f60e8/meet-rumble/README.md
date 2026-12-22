# meet-rumble: pad feel for bodies hitting buildings (Controls, 2026-12-21)

Cut on d1ab198a. Page: `docs/controls/meet-rumble.md` (in the patch).

| File | Owner | sha1 | What |
| :--- | :--- | :--- | :--- |
| `meet-rumble.patch` | Controls | c85596dae57f | `sim/input/haptics.gd` (eight kinds, the `building_hit` mapping), `haptics_test.gd` (44 kinds), new `meet_rumble_test.gd` and its uid, the page |
| `needs-simulation.patch` | **Simulation's grant** | 43a73ecb3f09 | one line in `sim/core/meet.gd`: `e.owner` = who sent the body (-1 nobody known) |

Land the two together: without the grant the body still feels it, the sender does not, and the test's real-call rows fail. No switch of its own: it rides `hapticImpact` (on) and only reads events the meet writes (off on main). `e.owner` is in the event hash, and only a meet-on match writes this event, so a default match hashes as before.

The `impact-haptics` park folder beside this one is stale: its patch landed long ago and no longer applies.

**Re-cut 2026-12-21 (the horde-default lint):** the test's one real match now names `"horde": false`, so in Orb's state it is no longer a Pile-On with idle seats. That one line is the only change. `lint-horde-default` passes with it (on 57770574). **The test has not been re-run since, in either state:** no Godot runs while Simulation's gate has the PC.

**Re-cut 2026-12-21 night (one shake per contact):** in a played Pile-On an enemy sliding down a wall sent `building_hit` nearly every tick, and only the kind's 220 ms gap limited the rumble, about four shakes a second. Now one shake per body and building, again only after 15 ticks (a quarter second) off it (`haptics.gd` `_new_meet`, from the event's tick). `meet_rumble_test` gets 5 rows for it, and its fabricated and real calls now mark each one a new contact. **This re-cut has not been run in Godot** (read only, on the EP's word): run `meet_rumble_test` before or as it lands. There is no distance limit: whoever sent a body feels it meet the wall however far off.

## Checked (scratch clone of d1ab198a, headless, one Godot at a time; before both re-cuts)
- `meet_rumble_test` 28/0 (every outcome through the mapping and through the real `SimMeet.meet` call), `haptics_test` 97/0, `impact_haptics_test` 58/0, `full_send_haptic_test` 14/0, `charge_lost_test` 45/0, `stage_cue_test` 25/0, `grab_charge_rumble_test` 32/0, `params_cache_test` 36/0, `horde_refusals_test` 47/0.
- `sim/core/tools/meet_check.gd` with the grant: 0 failed.
- Not run: parity/golden, the whole input suite, a real pad. No meet-on match in the computer's own play reached a building in 7 tries (3 duels, 4 Pile-On in town), so the feel is checked on the real call, not in a fight.
