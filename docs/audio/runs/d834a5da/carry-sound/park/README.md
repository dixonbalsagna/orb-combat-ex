# carry-sound: the horde's sounds follow a felled body into its flight slot (Audio and Music, 2026-12-11)

`carry-sound.patch` (sha1 `f02c51f0fe3f`, +215 lines, nothing removed, 0 CRLF). Audio files only. No Tools or Encounter change is needed, and it can land before or after Encounter's wiring of the fall flight. Applies on `d834a5dad`.

## What it does

- **`horde_carry` is a named silence.** The same body is on the same flight, so nothing new sounds.
- **What is held by slot changes with the bodies** (`audio_horde.gd` `begin`, called by `audio_cues.gd`): whether this body's fall has been heard (so its landing stays silent), and its footfall timer. It runs before any event of the tick is read, because the sim renames the tick's events to the new slots.
- **Nothing else follows a pack body.** The send's whoosh is a one-shot, pack bodies have no voice, and Pile-On refuses beams, so there is no loop to hand over.
- **Behind the switch:** with `flight.enabled` off the sim never sends the cue, and `begin` does nothing.

## One real fault this closes

A body lands in a flight slot and, on the same tick, another is carried into it (a charged shot fells after the landings are read). The sim renames the old landing to the place. With nothing handed over, the old landing sounds, far above the screen, and **the new fall is silent**.

## Checks

On `6507ba615` plus the patch:
- All 21 audio checks with the switch off, and again with `flight.enabled` on in a scratch copy: exit 0, 0 failed rows, 0 script errors. In the first run `warm_async_check` (a timing check this patch does not touch) failed two rows on a loaded PC; it passed with the switch on and on a rerun with it off.
- `host_check` reads the same as on main.

On `d834a5dad` plus the patch: `horde_sound_check` 123 rows, 0 failed (108 on main; 15 are new); `scene_check` and `host_check` pass; `validate.js` 354 files, 0 errors; content screen 0 failing hits.

The new rows, "the fall flight":
- A medium's send and a heavy's launch, three seeds each, flown twice from the same start, left in place and carried: the same sounds at the same places until the landing.
- The same-tick case, staged and in a real match, each with a control that loses the fall.
- All nine slots; every horde cue the sim sends is in the data.

## Not checked

- **With Encounter's wiring:** it is not on main, so the checks call `SimHorde.carry` themselves.
- **By ear:** nobody has listened. With the flight on, a place refills at once, so the arrival whoosh comes right after a send. Listen for whether that crowds the fall.
