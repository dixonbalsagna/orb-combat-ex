# The partner inset: its two cues

Audio, 2026-12-20. Built to Camera's call (docs/camera/partner-inset-plan.md) and gated on 4242f086b. What plays is in `docs/audio/horde-sounds.md` ("The partner inset"), which the first patch adds; the plan is `docs/audio/partner-inset-plan.md`.

## The call

The host calls `AudioCues.partner_inset(S, kind, partner_slot)`: for every **stakes** moment of the partner (whether or not a strip opens, unless it is in your own picture), and for an **awesome** one only when its strip opens; never for a hold, an Up hold, a show-off or the voice panel. It is render-side, so with `partnerInset` off nothing calls it and main is unchanged: no switch of Audio's own. The cue does not come back from the call: it sounds from that tick's `consume` (the host plays that output as always), because only there are the tick's own tells known.

## The patches (land together; they can land before or with Camera's)

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `partner-inset-sounds.patch` | `audio/audio_horde.gd`, `audio/audio_cues.gd`, `audio/data/horde_cues.json`, `audio/tools/horde_sound_check.gd`, `docs/audio/horde-sounds.md`, `docs/audio/partner-inset-plan.md` | Audio's |
| `grant-tools-horde-cues-schema.patch` | `tools/schemas/audio-horde-cues.schema.json`: the `inset` block | **Tools' (a grant)** |

## What it does

Two new low sounds in the middle (not panned to the partner), about 0.5 s: `inset.stakes` (a low swell that falls and settles into one soft thump) and `inset.awesome` (a low, warm rise). One voice each, rank 52, under a heavy hit (11 dB at the peak, measured before the limiter) and under every tell. A tell is a one-shot sound of rank 66 or more (the rear warning, the brink call, a perfect block, the wave's horn, a knock-out; never a loop like the wind): the cue waits until 20 ticks after the last one, checked every tick, and is dropped after 90. At least 3 s between two cues of one kind.

**For UI:** the captions are UI's, by class (`inset.stakes`, `inset.awesome`); the cue's group is `inset.<partner slot>` so UI names the partner (heard at the listener, so the nearest fighter would be wrong).

## Gates

Fresh copy of 4242f086b with both patches: all 20 audio checks 0 failed (the horde one's new rows: both sounds render and are warmed; one cue each, in the middle, group by slot; unknown kind or partner silent; the 3 s floor; a tell 5 ticks ago holds it 15 ticks, a newer tell holds it again, a wait that never clears is dropped, a loop is no tell; both sit 11 dB under a heavy hit and low (heard centroid 212 and 248 Hz, 0.1% over 2 kHz); stakes falls and awesome rises; three real two-seat matches with an inset asked every 2 s: 87 cues, none within 20 ticks of a tell, the sim unchanged). `validate.js` 0 errors, its self-test 10734/10734, content screen 0, no user paths. Orb's state: brawl, warm, tone and `audio_proof_main` 0 failed; `horde_sound_check` 7 failed, the thud rows that wait on Orb's pick (the same 7 without this patch).

## Owed

**The clip for Orb** (a fight with and without the two cues): the PC was at 100% load and two takes came out starved (0.5 s of sound missing), so none is made. The recorder is kept; I record it when the machine is quiet.

## For Orb to judge (nobody has listened)

1. Can you tell the two kinds apart without looking at the strip?
2. Are they low and short enough to sit under the fight?
