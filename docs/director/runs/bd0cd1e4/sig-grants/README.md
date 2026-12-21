# Signature scenes staged by the stick's beam (grants for Tools and Rendering)

Encounter, 21 December. This fixes CI's Flash count on 932f5d3d7, which had six problems:
- "signature" and "signaturecity", normal and reduced, showed no beam outcome at all. The signature window (ticks 61 to 180) was empty too.
- "clashcity", normal and reduced, showed no CLASH.

All three scenes still pressed RT + B. Since sig-off-face (rulings-2026-12-20 sections 5 and 7), RT + B is the plain B, so no beam was fired. This follows the clash grants, which landed for "clash" only.

## The two patches (the same change in both files; the mirror self-test compares them)

- `grant-tools-flash-worst-sig.patch` changes tools/flash/flash_worst.gd and needs Tools' yes.
- `grant-rendering-flash-capture-sig.patch` changes render/tools/flash_capture.gd and needs Rendering's yes.

Each patch is +18/-12 and changes two things.

1. **`_signature`** (used by signature, signaturecity and signaturedummy). Player one fires the stick's beam held to its top, as `_clash` does:
   - RB and the right stick toward the rival, held for the top stage's ticks plus 6, then let go.
   - The push turns over once if the game reads it as away (its hold is not taken two ticks in), with the same sign memory as the clash.
   - The first hold starts at tick 20, then one every 150 ticks, so the first outcome lands inside the signature window.
   - The light is tapped in the rest of each cycle, as before.
2. **clashcity** calls `_clash(t, S)` after `_to_the_city(S)`. It is the clash's own staging, set beside the tallest tower. Before, it held RT and pressed B, which is no longer a signature.

## Checked (main bd0cd1e41 plus both patches, main's data)

- `node tools/flash/selftest.js`: ok, 105 checks. The mirror rows for `_signature`, `_clash`, `_rstick` and the drive's presses are all the same in both files.
- `flash_worst.gd --only=signature,signaturecity,clashcity` (seed 12345, 1,500 ticks, both modes):

  | Scene | Outcomes, normal and reduced (the same) | Count |
  | :--- | :--- | :--- |
  | signature | CLASH at 72 and 1292, HIT at 705 | ok: normal 2.35/2.5, rate 6/6; reduced 1.00/1 |
  | signaturecity | CLASH at 72, HIT at 1305 | ok: normal 2.34/2.5; reduced 1.00/1 |
  | clashcity | CLASH at 131, HIT at 674, 958, 1182 and 1460 | ok: normal 2.00/2.5; reduced 1.00/1 |

- `window-check.mjs`: signature-normal and signature-reduced hold beam_outcome in ticks 61 to 180. The clash windows read "missing" only because "clash" was not in this run.
- `check-log.js`: none of the three scenes has a problem. What it lists comes from the sets this run left out (the AI matches and the other scenes).
- signaturedummy (`--only=signaturedummy`, 5,400 ticks) uses `_signature` too. It is ok in both modes for both fighters:
  - damage 319 and 338, building falls 33 and 36, beam outcomes 8 and 12;
  - normal weight 2.34 and 2.47 of 2.5, rate 6/6; reduced 1.00/1.

## Risks

- Some normal-mode readings are on the line. They pass, but one more small flash in the worst 60 ticks would fail them:
  - signature, signaturecity and signaturedummy normal read a rate of 6 of 6;
  - signaturedummy with the RIVAL reads a weight of 2.47 of 2.5.
- The nightly's signature window was measured on the old RT + B signature (2026-11-14). It now holds a stick beam's clash at tick 72, so the reading inside it is new.
