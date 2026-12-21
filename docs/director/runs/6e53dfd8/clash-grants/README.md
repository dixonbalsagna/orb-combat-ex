# The flash count's clash scene after sig-off-face (two grants)

Encounter, 21 December, for the EP (urgent, Orb's copy). The flash count's clash clips (clash-normal, clash-reduced, clash-night-normal, clash-night-reduced) read no `beam_outcome:CLASH` since Encounter's sig-off-face landed. The clash scene fired both signatures with RT + B, which is the plain B now (Game Design's rulings of 20 December, §5 and §7). Two files stage it, and each says the other is the same:
- Tools' `tools/flash/flash_worst.gd`, `_clash`: CI's flash count, headless;
- Rendering's `render/tools/flash_capture.gd`, `_clash`: the capture.

## The new staging (the same in both)

- **The signature is the stick's beam held to its top:** RB and the right stick toward the rival, held for the top stage's ticks (each fighter's ladder by its power, `ownMove.stageTicks`), then let go.
- **Two beams let go together don't meet as an answer**, so the second is the answer. Ten ticks after the shooter lets go, the other presses RB toward the shooter: with the beam trial off, that's the stick's fire-back while the beam's window is open. With the trial on, it's its own beam, held 20 ticks and let go.
- **Every 250 ticks**, from tick 90 (a clip's first 60 frames count no change), a shot and its answer, the shooter taking turns. In the last 70 ticks they walk apart if near, so the next is from range. Ki is kept full, as before.
- **The pad's stick is read on the screen.** Each fighter's push toward the rival starts as the world's way. If the game reads it as away (its hold not taken two ticks in), it turns over once, and then holds. In Orb's state one fighter's "toward" was read as away.
- **The windows are unchanged:** the clash still falls in 61 to 240.

## The patches

| Patch | File | Whose |
| :--- | :--- | :--- |
| `grant-tools-flash-worst.patch` | `tools/flash/flash_worst.gd` (39 in, 11 out) | **Tools'** |
| `grant-rendering-flash-capture.patch` | `render/tools/flash_capture.gd` (39 in, 11 out) | **Rendering's** |

Both apply on 6e53dfd8d.

## Gates

On 24ca8ceb1 with both patches:
- **Main's data, CI's flash count:** `flash_worst.gd --only=clash,clashcity`, 0 script errors. Then `window-check.mjs` over its run files, with the windows trimmed to the four clash clips: all four hold `beam_outcome:CLASH` in ticks 61 to 240. Before the patch, none did.
- **Both scripts parse and load** (`flash_capture.gd` and `flash_worst.gd`).
- **Orb's state isn't solved yet.** There the beam trial is on, so the beams are beams in the air, and they miss: the fighters stand at different heights, and a stick pushed flat aims flat. A stick aimed at the rival's chest didn't start a beam at all. CI's flash count builds main's data, not Orb's state, so these grants unblock CI. Orb's state needs a staging that aims the beam in the air, which is Tools' and Rendering's call, with Encounter's help if wanted.
