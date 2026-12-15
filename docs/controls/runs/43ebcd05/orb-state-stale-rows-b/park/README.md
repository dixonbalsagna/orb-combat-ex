# The last two out-of-date rows in Orb's state (park, 2026-12-14)

Controls. Completes the list: with `orb-state-stale-rows`, `toggle-equals-hold` and `stray-beams-trial`, every input script that ran in Orb's state is either clean or in a park of mine (the beam-rumble-gap pair fixes haptics_test and grab_charge_rumble_test).

`stale-rows-b.patch` (sha1 dd209b8a12ccd50efaec7406cc404e67d130fe8c, 2 files, 0 CR bytes), on main at 5df4d468e. Tests only; each file pins what Orb's state changes, in the process itself (memory only):

| Script | What Orb's state changed | Pin |
|---|---|---|
| dash_handover_test | the "off" control wants the tap's carry over 3.5 body heights beyond the stick alone; Pile-On puts a pack in the way (2.42) and the ballistic model moves it again (3.30) | `su["horde"] = false` in `_carry`; `SimShots.ballisticOverride = 0` for the run, put back at the end |
| touch_glue_test | Pile-On makes a tap a lunge at the pack, and `grab_charge` makes B a charge, so a swipe up on B's cell starts no exchange | `SimHorde.on_ = false` and `grabCharge` off at the top, as `grab_charge_rumble_test` sets its trial |

Proof: both scripts 18/0 and 16/0 on main's data and in Orb's state with Pile-On on. Records: `docs/controls/runs/5df4d468/orb-state-reruns/`. No sim, data or shipped file changes.
