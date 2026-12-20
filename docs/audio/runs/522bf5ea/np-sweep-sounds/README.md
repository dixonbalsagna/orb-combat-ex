# Pile-On beams: the sound of a beam through the pack

Audio, 2026-12-20. Built and gated on 446ddeff6 (Encounter's beams in Pile-On, 88dcb4486). What plays is in `docs/audio/horde-sounds.md` ("A beam through the pack"), which the first patch adds. Heard only with `data/fight/horde.json` `beams.enabled` on (and the beam in space): off, the sim sends no `beam_touch` on a pack body and nothing changes.

## The patches (land together)

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-sweep-sounds.patch` | `audio/audio_horde.gd`, `audio/audio_cues.gd` (one hook in `_damage`), `audio/data/horde_cues.json`, `audio/tools/horde_sound_check.gd`, `docs/audio/horde-sounds.md`, `docs/audio/pile-on-juggle-plan.md` | Audio's |
| `grant-tools-horde-cues-schema.patch` | `tools/schemas/audio-horde-cues.schema.json`: the `sweep` block | **Tools' (a grant)** |

## What it does

A beam's front passes the pack one body at a time (measured over 208 beams in 16 matches: 93 took one body, 52 two, 11 three; in 206 of 218 ticks with a touch it was a single body; the first to the last touch median 0 ticks, 90th percentile 13, most 33). So "one rush a tick" would have been one rush a body. Instead: one tearing rush for the beam (`horde.sweep`, new), 5 live ticks after the first body so the beam's own blast, usually on the same tick, comes first; each body after it within 45 ticks is a small thud (`horde.fell`, quiet, a little higher); bodies on the same tick as the first make the rush louder; a higher stage too. The bodies' own heavy hit and launch thud are dropped. A body the beam breaks still cracks. No caption of its own (the beam's `[beam]` stays).

## Measured

- One rush carries about as much as one heavy hit before the limiter: +0.7 dB over its loudest quarter second, peak +0.6 dB.
- Clip off the game's players after the limiter (`wav/beam-through-crowd.wav`): the same beam through three bodies, today's sounds then the new ones. Loudest quarter second -7 dB before, about -10 dB after: it replaces a pile of heavy hits, so it is quieter overall, by design.
- Eight seeded matches with beams forced on, juggle off and on: 104 beams, 202 bodies touched, 104 rushes, 58 thuds, no beam damage on a pack body left to make a hit sound of its own.

## Gates (fresh copy of 446ddeff6 with both patches)

- All 20 audio checks 0 failed; `validate.js` 365 files, 0 errors; its self-test 10734 of 10734; content screen 0; no user paths.
- Orb's state: brawl, warm, tone and beam_sound 0 failed; `horde_sound_check` 7 failed, the thud rows that wait on Orb's pick (the same 7 without this patch).

## UI

Nothing: no new caption.

## For Orb to judge (nobody has listened)

1. Does one rush read as "the beam went through them", or is it too small beside the blast?
2. Are the small thuds after it a good count of bodies, or clutter?
