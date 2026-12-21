# Parked: `escape` leaves the input record; `taunt` joins it

Controls, 2026-12-20. From the EP's briefs of 19 and 20 December (rulings-2026-12-19 section 8.1; Encounter's `taunt` field; Simulation's five changes; Netcode's amended lines). **Goes on top of `w13-target-clicks`** (all four of its patches). Gated on main fb1688750 plus those; the stack still applies on f4db51e3b. **Re-cut 2026-12-20 on 73b99509a:** `needs-encounter.patch` only (Encounter's `horde.gd` and `horde_check.gd` moved under it: the hold step's escape clause and T14's `escape` branch are in new lines); the other patches applied as they were. It applies before Encounter's sig-off-face. Records: `docs/controls/runs/fb168875/w14-final/`.

**All six patches land together:** without any one of them a script fails to compile or a gate fails.

| Patch | Owner | Lines | sha1 |
| :--- | :--- | :--- | :--- |
| `w14-escape-retire.patch` | Controls | the record (`intent.gd`: no `escape`; `taunt`; `VERSION` 4 to 5), the layout, touch (the swipe up on Guard is gone), `input_data.gd` (the freed-R3 block is dead code, removed), `actions.json` (no `escape` action), tests, probes, three doc pages | e52d37fc8a127fbc43c3ed562ca9dae9998fabd2 |
| `needs-simulation.patch` | **Simulation** (their yes, with five changes) | `hash.gd` `INTENT` (`"escape"` out, `"taunt"` in); `intro.gd`, `well.gd` (the "any press" reads); `wounds.gd` `gateIntent` (a stun drops `taunt`); `tools/parity.gd` (the stun gate's taunt rows, two packing rows); `tools/golden_recipes.gd` (the fuzz draws special 1, 2, 3 or 7); **`test/golden.json`, regenerated once** | 20228c2545c536d8e5df000a053760cd473fda0b |
| `needs-encounter.patch` | **Encounter** (their yes) | `horde.gd` (112-113: the press no longer lets the target go; the hold step's escape clause), `bands.gd` 336, `beam_move.gd` 343, `tools/horde_check.gd` (T13's Escape row becomes a dodge row; T14's Escape cause) | c4a9c44c323f90ffb282256e5d0b0ad157c4fdb1 |
| `needs-netcode.patch` | **Netcode** (their amended file) | `lan.gd` (the edge list; holds back `taunt`), `bot.gd` (the field goes, its random draw stays), `handshake.gd` (`PROTO` 10 to 11: old and new builds refuse each other at hello) | 40a3f3b2203c229f6827da2832ea3bd0db9786b3 |
| `needs-qa.patch` | **QA** (their yes) | `qa/godot/stray_count.gd` (the edge list) | eafdc3197f315c8954f1ac79988d17f8f654dd19 |
| `needs-ui.patch` | **UI** | `ui/data/settings.json` (the action's label and help), `ui_remap_model.gd` (its place in the order), the pseudo-locale file | faa375a7a8e71548c8753c9a3d92f5ca8399d8c4 |

## What changes

- **The record:** `escape` is gone; bit 42 is spare and `unpack` ignores it. `taunt` (0 none, 1 Left, 2 Right, 3 Down) travels as `special` 4 to 6 and comes back as `taunt` with `special` 0; the hub and layout write `taunt`, never a raw 4 to 6. A power special on the same tick wins. No word changes width.
- **The intent version is 5**, so a replay saved before is refused, and the handshake's `PROTO` is 11, so an old build and a new one refuse each other at hello.
- **The golden changes for two reasons:** the hashed list (a field out, one in) and the fuzz's `special` draw. With both put back on the same tree, the golden equals main's exactly: **no sim behaviour changes.**
- **One behaviour does go:** in Pile-On an Escape press let the target go. Flying past the leash still does.
- LB with LT is the dodge out of guard and nothing more.

## Gates (main fb1688750 and the whole stack, every new switch off)

| Gate | Result |
| :--- | :--- |
| Data job (41 steps) | 41 rc 0 |
| `sim/input/test/*_test.gd` | 56 of 56 pass |
| `golden.gd` regenerated; the control run | differs from main; control identical to main |
| `parity.gd` on the new golden | golden check passed |
| `horde_check`; `snap_rules_check` | 399 checks, 0 failed; 0 failed |
| `horde_check -- --trial`, Orb's full state | 401 checks, 0 failed |
| `word_check`; `transport_check` and its control | 636 checks, 0 failed; pass; 4 of 4 caught |
| `replay_xproc_check` and its control | 6 replays pass; 4 of 4 caught |
| `desync_check`, and the trial setup `--seeds=auto` on lan and p120; controls | 18, 5 and 5 runs pass; 10 and 2 breaks caught |
| `rollback_check` 1200, and the trial setup; controls | 21,600 and 120 comparisons, 0 failures; 14 and 4 breaks caught |
| `ui/tools/hud_check.gd` | 9,242 checks, 0 failed |

Not run: the render gates, Audio's and Camera's own checks (they name `escape` only as a cue's text, which stays), a real pad.

## NEEDS FROM EP

- The grants above (Simulation, Encounter, QA and Netcode have answered; UI's to hear from).
- **UI, words left stale by this** (not in the patch): `ui/data/howto.json`'s "Escape (get out of a fight)", the touch "Escape: swipe up on Guard", the vanish line (shown only with `vanish_live`, off), and six `escape` rows in `hints.json`.
- **Audio, Haptics:** the cue reason `escape` can no longer be sent for a target let go; their rows for it are harmless.

## NEXT

Frozen until the EP confirms the commit. After it: Up's binding (`partnerRing`, `docs/controls/ask-simulation-record.md`) when Simulation's ring core is in.
