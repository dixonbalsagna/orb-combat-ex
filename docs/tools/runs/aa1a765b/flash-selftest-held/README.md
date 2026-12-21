# The flash self-test's mirror check: the pressed-buttons map may be named differently (Tools, 2026-12-21)

For the EP, urgent. CI's "Flash analysers' self-test" failed 1 of 104 ("Rendering's capture hook stages the same collapse _clash as flash_worst.gd") after Encounter's clash grants gave both files the same `_clash` except for the name of each file's own pressed-buttons map (`held` in `tools/flash/flash_worst.gd`, `_held` in `render/tools/flash_capture.gd`). One patch, `flash-selftest-held.patch`, on `tools/flash/selftest.js`, applies on today's main; frozen until you commit it.

- The line-for-line comparison of the staging functions now reads `_held` as `held` (the one name allowed to differ), and the new `_rstick` helper (the clash's right-stick sender, in both files) joins the compared list so the mirror covers it too.
- Checked on a clean clone of main: `node tools/flash/selftest.js` 105 checks ok (was 1 of 104 failing). The mirror stays honest: a changed line in Rendering's `_clash` (the hold length) still fails the check.
