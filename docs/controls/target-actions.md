# The target actions: the stick clicks and the keys (switches.targetClicks, switches.targetActions)

Owner: Controls. Orb's answers of 2026-12-19 (`docs/ep/reviews/orb-answers-2026-12-19.md`): layout 1 of `docs/controls/stick-click-targeting.md`, the clicks do nothing in a one-on-one, and the D-pad is the taunts' (`docs/controls/dpad-taunts.md`; Up is a camera control, rulings-2026-12-19 section 9.6). The game never reads a button for targeting: it reads named actions, and which control sends each is a line of data.

## Where each action is

| Action | What it is for | Pad | One player | Swapped | Shared, left | Shared, right | Switch |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `target_next` | the next enemy | **L3** | O | L | C | 9 | clicks (pad), actions (keys) |
| `target_nearest` | the nearest enemy | **R3** | Z | H | 3 | Minus | clicks |
| `target_auto` | auto-target on or off | **L3 and R3 together** | B | N | 4 | Equal | clicks |
| `target_prev` | the previous enemy | none (Remap) | U | J | 1 | 8 | actions |
| `target_partner` | headed for your partner | none (Remap) | H | K | Tab | 0 | actions |
| `target_call` | "I need you" | none (Remap) | M | I | 2 | 7 | actions |

Data: `data/input/layouts.json`, `clickBindings` (joined while `switches.targetClicks` is on) and `targetBindings` (keys, joined while `switches.targetActions` is on). Both switches are off. The left-handed swap carries the clicks with the sticks. Touch has none (parked).

## The clicks

- **One click acts on its release, or 6 ticks (a tenth of a second) after the press if held**, so that the other click can join it. Both within 6 ticks, in either order, are auto-target alone.
- **The attack stick's click is nothing while that stick is pushed past `target.clickStickMax` (0.35).** A hard flick clicks the stick, and a surprise target is what Orb asked to be rid of. The move stick's click works while steering.
- **No stick click is Escape.** With the clicks on, a single-control Escape on a click leaves the preset (the Simple pad's R3; Arena's was already freed by `strike.freeR3`).
- **The brace button gives up L3.** The brace is still the LB flick. A player whose brace style is the button ("press", the flick read off) keeps the button on L3 and has no next-target click; they can give next a button in Remap.
- A click keeps no move push (the claw rule is for a thumb that leaves its stick). A pause drops a waiting click.

## The record

`SimIntent`'s second word (31 bits, on main since 2026-12-18): `targetCmd`, bits 27 to 29 (1 previous, 2 next, 3 partner, 4 call, 5 nearest), an edge; `targetManual`, bit 30, a **level**: auto-targeting is off for this player. The layout writes the command, the hub writes the level (`SimInputHub.set_auto_target`, `auto_target_of`), both only with the right stick on. A prediction keeps bit 30 (Netcode's line). **The sim reads neither yet**: with the switch on, the clicks do nothing in a match until Encounter builds them.

## Auto-target

A per-player setting, on to start, kept across matches. Both clicks flip it; a settings row sets it. When it flips by the clicks the pad says which way: **two quick taps for on, one slow tap for off** (none with Target tap set to Off). In a one-on-one the host calls `set_target_clicks_live(false)` and the clicks then flip nothing.

**What off means** (Game Design, rulings-2026-12-19 section 8.4; Encounter builds it). The game never picks a target for you. Pointing, the clicks and the hold's take still pick, because each is your own act.
- **Your target falls:** you have nobody, with the change's sound and no new pick. A kept press on its way to the fallen body is dropped with its cue.
- **A press with no target** takes only the enemy you point at. Otherwise it swings at the air and turns you, and a hold of it takes the enemy you face and flies.
- **Off with it:** the near-first rule, the two automatic steps after it, and Team Battle's ease across.

## What holds from the first cuts

- A press is an **edge**: it waits for a step, a held control is not a second press, and it changes nothing else in the record.
- `SimInputHub.target_actions_of(slot)` reports each slot's actions from its last `intent`.
- **The strike D-pad mirror keeps priority** over any target action a player has put on the D-pad. The Back-and-direction chords remain in the code for such a binding; no shipped preset uses them.
- **Remap:** next and nearest are rows on L3 and R3 that a player can move; both clicks is a fixed row; previous and call are empty rows a player can fill. There is **no row for partner** ("Head for partner" is the parked partner flight, not built), though the record and the keys' data keep it.
- The chosen-tap rules (`target-tap.md`): one tap for a chosen change, and the knock when there is nobody to switch to.
- **Off is byte-identical.** With both switches off nothing is bound or joined, and every record is the one it always was.

## The D-pad: taunts and the partner view (switches.dpadTaunts, switches.partnerView; both off)

Orb, 2026-12-19; Game Design, rulings sections 8.2 and 9.7.

| Action | Pad | One player | Swapped | Shared, left | Shared, right | Carried as |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `taunt_1` | D-pad left | 1 | 8 | 5 | Left arrow | `SimIntent.taunt` 1 |
| `taunt_2` | D-pad right | 2 | 9 | 6 | Right arrow | 2 |
| `taunt_3` | D-pad down | 3 | 0 | Backquote | Down arrow | 3 |
| `partner_view` | D-pad up | 4 | 7 | X | Up arrow | the ring's 6 and 7 with the rings on, else never in the record |

- Data: `tauntBindings` and `viewBindings`. A pad that strikes on the D-pad uses Back held and a direction. The left-handed swap puts them on the face buttons.
- **A taunt is an edge, `SimIntent.taunt` 1 to 3.** On the record it travels as `special` 4 to 6, and `unpack` gives it back as `taunt` with `special` 0, so nothing that reads `special` sees one. It takes no armed stance and works with the right stick off.
- **Up is a tap or a short hold** (the hold line is `tapHold.holdStart`): let go sooner and it is a tap; reach the line and it is one `hold`. The host takes them with `SimInputHub.take_view_events()` for the camera. They are not on the record, so nothing in the sim can read them and the other machine never sees them. This hand-off serves the partner strip.
- **The ring (rulings-2026-12-19 section 9.7):** with `data/fight/rings.json` `enabled` on, the same tap and hold also go into the record, as `targetCmd` 6 (swing the ring toward the partner) and 7 (toggle the lock), for rollback and the other machine. A target command on the same tick wins the field. Only a match with rings reads them; with the data off, nothing changes. No on-screen hint yet: the split picture and rings step 2 come first.

## Escape is no button

No pad or key preset binds it (the R3 of the Simple pad and the keys C, X and Quote are free of it), Remap lists no row for it, a saved binding of it is dropped on load, and LB with LT together (the old vanish) send nothing. Getting away is holding dodge and flying off. The record has no `escape` field any more (its bit, 42, is spare and `unpack` ignores it, so an older record still reads), and the touch swipe up on Guard that sent it is gone.

## Tests

`sim/input/test/target_clicks_test.gd` (93 checks): the data, off, the single clicks and their timing, the chord in both orders and at its edges, the flick guard (and swapped), the brace style, the swap, the keys, Remap, the hub's level and rumble, the one-on-one word, and the right stick off. `target_actions_test.gd` (358 checks) keeps the mechanism's rows, putting the old D-pad set on the pads itself. `dpad_test.gd` (110 checks): the taunts, the view's tap and hold, the Back chords, the swap, Remap, the hub, and no Escape anywhere.
