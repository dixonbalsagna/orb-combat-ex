# Parked: the signature leaves the face buttons (UI's half)

UI & UX, 2026-12-20, on the EP's brief (Orb, 2026-11-01: beams from the right stick only; Controls' `docs/controls/pending/sig-off-face/`). All UI's files; no grant.

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `sig-off-face.patch` | UI | the legend, the words, the data, the checks, the page note | e56063aed3af |

**Order:** after the whole UI stack, `pile-hints-charge` and `target-clicks-ui` (it edits the same long line of `terms.json` as `target-clicks-ui`; without that park it does not apply). Applies clean in that order on main c8cc63301, 0 CR. It does not need Controls' or Encounter's sig-off-face to apply.

## What the player sees

- **The legend:** no "Signature (hold)" row in any mode or stance; the charging stance's B reads as every B does (Heavy under the three strengths). Nothing else in the duel legend changes: B was already "Big blow". The row only ever showed with `three_strengths`, which is off on main, so today's legend does not change.
- **Pile-On:** the `sig_chord` refusal goes (nothing left to refuse).
- **How to play:** the plan line ("You are the fighter...") says "hold power, charge a beam to its top for your signature, transform" in place of "call your signature". The words suit every device (the keyboard page must not name a stick).
- **The Controls page** calls B "Big blow", as the legend does (it said "Signature"), and its help reads "A slow, hard blow. Your signature is a beam held to its top." A key named in a refusal says "L is already Big blow."

## Gates

`ui/tools/hud_check.gd` 9,316 checks, 0 failed (with the whole stack); `frame_cost_check.gd` 14, 0 failed; `node tools/validate.js` 0 errors; the data job 43 steps, 0 failed. Updated checks: the three strengths (no chord row, charging B is Heavy), the pile hints (no chord row in either mode); new: the words (no "Signature (hold)", no "call your signature", the plan and guide name a beam held to its top, B's name on the Controls page). Not seen as a still.

## Not done (not mine, or waiting)

- **Narrative:** the guided match's sixth beat (`reads.json`): "Charge, then call your signature." and its alt, nudge and done lines. They describe the old press; the beat itself is Encounter's.
- **Game Design / Encounter:** the last stand's "Free signature" card has no button left (Controls' note 2).
- `stances.json`: the martial B cell "Signature" and the charging B cell "Ultimate (hold)" (`_live: false`); the touch line "swipe up for your signature" (phone work is parked, ADR 0011); `docs/ui/strings.md` (an inventory from 2026-10-12, not kept).

## Words for Legal and Narrative

"charge a beam to its top for your signature" (in the plan line); the Controls page's "Big blow" and "A slow, hard blow. Your signature is a beam held to its top."
