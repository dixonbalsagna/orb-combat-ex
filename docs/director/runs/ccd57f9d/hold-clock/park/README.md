# A stick push held through a hit-stop is still the same press

Encounter, 17 December. From QA's gate read on c66d2c3ab ([docs/qa/runs/c66d2c3a/charge-gate](../../../qa/runs/c66d2c3a/charge-gate/README.md)): 61 of the player's held charges were "spent" with nothing to show for them. Game Design ruled on the slipped snaps ([rulings-2026-12-13.md](../../../design/rulings-2026-12-13.md) section 7: a snap the rival slipped is won by the rival's dodge), so no code changes for those. This park is the rest: one real bug, fixed here, and two kinds that the game gets right but QA's reader counts wrong. With grabCharge on (Orb's copy) only.

## The 61, traced

The player's side was traced tick by tick on QA's own seeds, on c66d2c3ab in Orb's state:

| QA's kind | Count | What it is | Here |
| :--- | ---: | :--- | :--- |
| a lunge | 33 | slipped snaps | Game Design: by design |
| a fly-in, a taunt answer | 7 + 1 | **a bug**: the stick held through a hit-stop read as let go | **fixed** |
| a queued press | 17 | an earlier press's approach, not this one's | QA's reader |
| other | 2 | a B charge held past its longest hold lets itself go (`grabCharge` `maxTicks`) | by design; QA's reader |

### The bug (8)

Asking whether the stick held now is the push a press came from compared two clocks. The stick's push is kept on the live clock (`DirBrawl._now`), which stops in a hit-stop or a freeze. The press is kept in sim ticks, which don't stop. A push held through a beam's hit fell behind the press by the hit-stop's length and read as let go, so a fly-in or a taunt answer made with the stick still down was spent as a tap.

### The queued presses (17) and "other" (2)

On room seeds 4 and 12, the B press is queued behind the approach of the player's **earlier** press, made 131 ticks (2.2 s) before it (ticks 35201 and 30610). That approach arrives 11 ticks after the B and opens its own exchange, and the queued B never reaches one. QA's reader ties each exchange to any press in the 90 ticks before it, so it pins this one on the B.

The two "other" holds are a B kept down past `maxTicks`. The game lets it go full by itself (its feed: LETS GO FULL), so the reader finds a held press with no let-go of the player's. Both need the reader to follow an exchange back to its approach's own press (`APPR_TICK`) and to count a release at `maxTicks` as a let-go. Nothing in the game changes.

## How it's built

- **`sim/director/brawl.gd`:**
  - Two slots join the grab-charge block (`GC_PST`, `GC_PTK`; `GC_N` 4 to 6). The block is written only with the switch on, so on main's data a duel's hashed state doesn't move. In Orb's state the player's first press now sizes the block. Before, their first B charge did, usually in the opening seconds.
  - `notePress(f, pt)` notes, for a player's press of tick `pt`, the stick's push it came from (the push's own start, `ST_AT`), or 0 when the stick isn't down and waiting for its blow. A press already noted keeps its note.
  - `pressHeld`'s stick branch asks `_samePush`: a press with a push noted is held while that same push is still down, whatever the clocks did between. A press with no push noted falls back to the clocks, as before.
- **`sim/director/bands.gd`:** each of the four places that record an approach's press (`APPR_TICK`) notes it.
- **`sim/director/exchange.gd`:** a press first read beside the rival is noted before its hold is read.
- **The rows** (`grab_charge_check`, `_pushClockRows`):
  - A stick push flying in, held through an 8-tick hit-stop, is still the same press (2, then 2). The negative control clears the note: by the clocks alone it reads as let go (0).
  - Let go and pushed again: the first press isn't held (0).
- **`chase_tap_check`, its "no slot is sized" row:** with the switch on, any press of the player's sizes the grab-charge block, which lies past the chase tap's, so the row's length test failed in Orb's state (686). There it now reads the chase tap's own slots instead: all 0. On main's data it reads the length as before (614).

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `hold-clock.patch` | Encounter | `brawl.gd`, `bands.gd`, `exchange.gd`, the `grab_charge_check` rows, `chase_tap_check` |

It applies on ccd57f9d4, today's main (the sight cap in). None of its files changed between 148aa9816, where its core checks ran, and ccd57f9d4.

## Results

One Godot job at a time. The core checks are on 148aa9816 with the patch. Stick chances landed after the first run, in the same `brawl.gd` and in `ai.json`, which every duel hashes. The wider sweep of checks that read `dirI` ran on 9af12f411 with the patch, before stick chances. Stick chances change only the Medium stick's hold-answer chances.

| Check | Main's data | Orb's state |
| :--- | :--- | :--- |
| `grab_charge_check` (`--ci`; Orb's `--trial --ci`) | 0 failed | 0 failed |
| `hold_answer_check` | 0 failed | |
| `chase_tap_check` | 0 failed | 0 failed |
| cross-process replays | pass: Hard 0ab1a7d5f766bc8e, Easy 030aadec406b8a81, Medium 94504f7cc412c89e, the same as main | |
| parity (golden) | pass | |
| fights | 0 failed | |
| determinism | | pass |
| `stick_lunge_check`, `flight_strike_check`, `stick_check` | | 0 failed each |
| `snap_rules_check`, `stray_beam_check` | 0 failed each | |

CI's data job, every node step (the two-fighter ratchet among them), on a clean ccd57f9d4 with the patch: 37 steps, 0 failed.

The `dirI` sweep, 9af12f411 with the patch, Orb's state (where the grab-charge block is written):

| Check | Result |
| :--- | :--- |
| `horde_check --trial` | 371 checks, 0 failed |
| `knock_wall`, `own_ending`, `pace`, `phrase`, `reads`, `relief`, `walk`, `arc`, `ending`, `flight_strike` | 0 failed |
| `hud_check`, `effects_check` | 0 failed |
| `snap_rules_check` | 44 failed, the same 44 in Orb's state without the patch: its rows assume the switches off |
| `stray_beam_check` | 7 failed, the same 7 in Orb's state without the patch |
