# Park: `horde_shrug` is a named silence (Audio and Music, 2026-12-11)

For Encounter's GB-020 (a winding bruiser or speedster shrugs a light). `horde_sound_check` fails on a horde cue the data does not name, so this lands **with Encounter's park** (landing it earlier does no harm: nothing sends the cue yet).

`shrug-cue.patch` (sha1 `6e1ee801b0e5`, no CRLF): one line in `audio/data/horde_cues.json`, made on `625fe3b6e`.

```
git apply docs/audio/pending/shrug-cue/shrug-cue.patch
```

Checked on `625fe3b6e`: `horde_sound_check` 0 failed, `validate.js` 0 errors. Not checked against Encounter's park, which was not in the tree: their cue's name must be exactly `horde_shrug`. Any text or source is covered.

Later, after Orb has played it: a dull absorb thud under a light hit, if the shrug does not read by the pose.
