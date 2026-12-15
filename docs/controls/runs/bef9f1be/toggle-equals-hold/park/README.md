# A toggled transform plays the same as a held one (park, 2026-12-14)

Controls. Settles `hold_toggle_test`'s six failures in Orb's state (the EP's ruling 3: Orb's build keeps the gravity well).

## The fault

`SimIntent.dodgeHeld` says the dodge control is physically down. With the transform chord (the dodge and power controls together) held, it was true for the whole count; with the chord toggled (fingers off after a moment) it went false the tick the finger lifted. The intents agreed in everything else, but two sim files read that bit as "his hands are on something": `sim/core/well.gd:224` (the gravity well's silence) and `sim/director/bands.gd:327` (any control active, which the grab-and-charges trial reads). So with the well or `grabCharge` on, a toggle player's sim differed from a hold player's. That is where `grab_charge` came in: it reads `bands.gd:327`, the well reads `well.gd:224`, and both read the one bit. Either row alone left some of the six failing, both reverted clears them.

## The fix (mine, `sim/input/layout.gd`)

While a transform chord is active (counting, latched, or sent and the fingers still down), its controls are not a dodge held: `_dodge_phys_down` skips a control that is in an active chord (`_in_chord`). The held and toggled chord now read the same on every tick. A plain dodge is unchanged (a toggled dodge with the finger up still reads not held; `dodge_held_test`'s ruling row stands), and so is a tap. The take-back reads the dodge on a face press, and a chord isn't one. Not behind a switch: nothing reads the bit during a chord except the two files above.

`hub-dodge-held.patch` (sha1 a5d2f634210709833236dbf306f3b18bdd65806c, 3 files, 0 CR bytes), on main at 5df4d468e:
- `layout.gd`: the fix.
- `dodge_held_test.gd`: two rows, a chord's controls aren't a dodge held and a toggled chord reads as the held one on all 70 ticks. Without the fix both fail; with it they pass.
- `hold_toggle_test.gd`: `_ko_match` says `"horde": false` (my own KO-from-state rows, landed in 8ffa4ac8d, ran a Pile-On in Orb's state, where a KO isn't the match's end; eight failures there).

## Proof (one Godot per lane, at most two lanes, below-normal priority, a fresh data folder per run)

- hold_toggle_test: 102 checks, 0 failed on main's data, in Orb's state as a duel, and in Orb's state with Pile-On on (it was 6 and then 8 failed).
- dodge_held_test 49/0, take_back_claw_test 55/0, flight_strike_b_test 29/0.
- The whole input suite, main's data with the patch: 4,650 checks, 0 failed (b_no_beam_layouts_test stops at its time limit, 900 s, as before; mash_probe not run). Records: `docs/controls/runs/5df4d468/toggle-equals-hold/`.
- The whole input suite in Orb's state with Pile-On on: what still fails is what is already parked or known: dash_handover (1), touch_glue (3), stray_beams (1; its park is `stray-beams-trial`), and haptics_test (6) and grab_charge_rumble_test (4), which `beam-rumble-gap`'s `orb-state-rows.patch` fixes. Nothing new.

## Notes

- The pack's first word doesn't carry `dodgeHeld`, so the file's own "same intent" rows never saw it; the second word does, so a replay or a network peer would see this bit change during a chord. Netcode: the bit is false from the chord's second control instead of true until the fingers lift; nothing on the wire changes shape.
- Not tried on a real pad.
