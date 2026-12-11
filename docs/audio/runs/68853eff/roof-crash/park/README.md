# Park: the roof send's sounds (Audio and Music, 2026-12-11)

**One patch, Audio's own files only.** `roof-crash.patch` (sha1 `0976f03052c9`, no CRLF), made on `68853effa`, applies and passes on `95b47df2e` and `5d78adba0` (World's newest roof change; `horde_sound_check` and `scene_check` re-run there). No sim, data/biomes or schema change, no Tools grant.

```
git apply docs/audio/pending/roof-crash/roof-crash.patch
```

**The listening pairs are in `wav/` and stay out of the repo** (the patch has none).

| File | What it is |
| :--- | :--- |
| `wav/roof-first-send-before.wav` / `-after.wav` | The heavy, the body through the roof, the house left standing, the crater. After: the timber and tile crash, then the settling |
| `wav/roof-second-send-before.wav` / `-after.wav` | The same house sent into again: it comes down. After: the crash, then the same collapse as before |

Each is a staged send at the game's level. All four are turned down by the same amount (the heavy at the start sets the peak), so before and after compare. The staged body is a duel fighter, so two things are edited to match what a pack body at a low tier would make: its voice and the neighbours its landing breaks are left out (a pack landing breaks none), and the heavy's own hit is put in.

## What it does

| Moment | New | In place of |
| :--- | :--- | :--- |
| Through the roof | `horde.roof.crash`: low thump, timber knocks, splintering, tiles (0.5 s, 3 takes) | that house's building hit |
| The house stands, holed | `horde.roof.settle`: from 0.3 s, two groans of the frame, tiles dropping, a beam landing (1.2 s, 2 takes) | that house's wall crack |
| The second send brings it down | the crash, then the buildings' own collapse | the crash for the building hit; the collapse unchanged |

- **The switch is World's** (`data/biomes/roof.json`). Off: the old sounds, nothing new rendered at warm-up, and no event field is read. There is no second switch to remember.
- **The hook:** a `building_hit` on a house by a body carrying World's roof-send mark (`WorldBrunt.MARK_ROOF`); holed is read with `WorldBrunt.holed`. Read only.
- **Voices:** as many as before. Each new sound takes the class, cap and rank of the one it replaces (the settling ranks 4 lower than the crack).
- **Captions:** the two that were there ("[building hit]", "[wall breaks]"). No UI change.

## Numbers

| | Peak | Loudest 250 ms |
| :--- | ---: | ---: |
| Today's hit and crack on a house | -4.7 dB | -22.0 dB |
| The crash | -7.5 dB | -21.5 dB |
| The settling | -17.0 dB | -27.9 dB |
| First send: crash and settling | -7.5 dB | -21.5 dB |
| Second send: crash and collapse | -3.7 dB | -15.6 dB |
| **The ceiling: a heavy's launch and a building's fall** | **+0.6 dB** | **-10.9 dB** |

- First send: 8.1 dB under the ceiling at the peak, 10.7 dB under over 250 ms. Second: 4.3 and 4.7 dB under.
- The crash is also under the pack's own layer of the launch alone (-7.0 / -16.4 dB).
- Never tinny: heard centroid 694 Hz for the crash against 756 for the hit and crack it replaces (tone check on its own: 604 Hz, 1.9% over 2 kHz); the settling 417 Hz, 0.4% over 2 kHz.
- Levels: `horde_roof` in `audio/data/horde_cues.json`, one number each (crash -3.5, settling -9).

## Checks

All 21 audio checks passed with the switch off and again with the roof and pack-landing switches on. The new rows are in `horde_sound_check` ("the roof send"): switch off and on, an unmarked hit unchanged, two staged sends, the sim's state the same with the sound read or not, the voice count, the levels. `host_check`'s log is the same on main and patched. `records/` holds the logs.

## Not covered

- **No pack fall offers a roof yet** (Encounter's part is not on main), so every send here is staged, as `roof_send_check` stages it. Worth one listen in a real Pile-On when it lands, mostly for how often the crash comes.
- With the roof send on and `packland.json` off, a landing still breaks neighbours and their crack and collapse play over the settling. They go on together in Orb's build, as ruled.
- A second send inside the settling's 1.2 s would leave it playing under the collapse. It is quiet, and the ruled ration (one roof send a seat every few seconds) makes it unlikely with one player.
- The struck body's own light slap still plays under the crash, as on any building hit.
- Nobody has listened to it.
