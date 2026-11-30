# Keyboard wording for the lines that name controller buttons (Game Design, 2026-11-29)

**Why:** UI's stills show a keyboard player being taught "RB + right stick: fire back". Every teaching or tip line that names a controller button needs a keyboard version, taken from the default keys in `data/input/layouts.json`.

**How the lines were found:** `node tools/l10n/strings.mjs --json` (1,784 strings today; `docs/ui/strings.md`'s 1,172 is the October count). I kept every line that names a pad button, a stick, a trigger, a shoulder or a face button, and checked each against the code that shows it.

**No mouse lines.** No layout binds the mouse (`layouts.json` has pad, keyboard and touch controls only), so there's nothing to word for it.

## The default keyboard (one player, `kb-solo`, the keyboard preset marked default)

| Does | Pad (Arena) | Key | Source in `layouts.json` `kb-solo` |
| :--- | :--- | :--- | :--- |
| Fly | left stick | W A S D | `move` |
| Strike (and the beam) | right stick | the arrow keys | `strikeBindings` `strike` |
| Light, Heavy, Big blow, Action | X, Y, B, A | J, K, L, I | `light`, `heavy`, `signature`, `context` |
| Specials (with Power held) | X, Y, A | J, K, I | `special1` to `special3`, layer `power` |
| Guard (the defensive stance) | LB | Shift | `guard` |
| Energy | RB | Q | `mode` |
| Dodge, sprint (the manoeuvre stance) | LT | Space | `dodge` |
| Power (the charging stance) | RT | E | `power` |
| Brace | L3 | X | `strikeBindings` `brace_key` |
| Escape | R3 | C | `escape` |

## The lines

**"Keys line"** is the wording for the one-player keyboard. **Template** is the same line with each key written as its action, so UI can fill in the player's own key (the How to play page already does this: `{defensive}`). That keeps the line right after a remap and on the other keyboard layouts (next section). I'd wire the templates; the keys line is what they print by default.

### Teaching lines in a match (`ui/data/terms.json`)

| # | Key | Pad line | Keys line | Template | Notes |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 1 | `prompt.teach_fire_back` | RB + right stick: fire back | **Q + an arrow key: fire back** | `{mode} + {strike}: fire back` | **New** key `teach_fire_back_keys`. Shown at `ui_event_hub.gd:1056`; pick it for a keyboard player the way `teach_beam` is picked (`m.device == "kbd"`, `ui_hud.gd:4676`) |
| 2 | `prompt.teach_beam_keys` (exists) | Hold right stick: beam. Let go to fire. | **Hold an arrow key: beam. Let go to fire.** | `Hold {strike}: beam. Let go to fire.` | **Fix.** Today's "Hold the arrows" reads as all four at once, and it's wrong on the other keyboard layouts |
| 3 | `prompt.teach_report_keys` (exists) | Press View + RB to report a problem | Press F9 to report a problem | as is | **Keep.** F9 is the report key (`ui_hud.gd:3834`) |
| 4 | `prompt.cap_open` | Open: press B | **Open: press L** | `Open: press {signature}` | **New** key `cap_open_keys`. B is the Big blow (`launcher_open` lights B's glyph, `ui_fighter_model.gd:115`). Pick by the human whose launch is open (`ui_hud.gd:4815`) |
| 5 | `prompt.pause_p2_join` | Player two: press any button to join | **Player two: press T to join** | as written | **New** key `pause_p2_join_key`, picked as `ui_join.gd` picks `join_key` (T, the existing keyboard join line) |

### How to play (`ui/data/howto.json`): the rows with fixed text

The rows with an `action` already draw the player's own key, so they're fine. These four have fixed text. **Corrected 2026-11-30 from UI's wiring:**
- Rows 7 and 9 never reach a keyboard player, and both are withdrawn.
- Row 8 doesn't reach one yet, and now should.
- See "UI's five gaps" below.

| # | Key | Pad line | Keys line | Template |
| ---: | :--- | :--- | :--- | :--- |
| 6 | `pages.0.items.5.text` | Nothing held: you fight with martial arts. Hold a shoulder button to change stance. | **Nothing held: you fight with martial arts. Hold Shift, Q, Space or E to change stance.** | `Hold {guard}, {mode}, {dodge} or {power} to change stance.` |
| 7 | `pages.1.items.7.text` (`rh_brace`) | Brace: hold guard and flick the move stick toward the blow you expect. Settings can make it a button. | **Brace: press X while holding W A S D toward the blow you expect.** | `Brace: press {brace_key} while holding {move} toward the blow you expect.` |
| 8 | `pages.1.items.10.text` (`rh_beam`) | Beam: hold Energy, hold the strike stick, let go to fire. | **Beam: hold Q, hold an arrow key, let go to fire.** | `Beam: hold {mode}, hold {strike}, let go to fire.` |
| 9 | `pages.2.items.2.text` | Tap a stance button to use it for your next blow, or hold it to stay in the stance. | **Tap a stance key to use it for your next blow, or hold it to stay in the stance.** | (no keys named) |

- **Row 7 is withdrawn:** the keyboard page's own `brace_key` row says it (gap 1).

### Settings help (`ui/data/options.json`, `settings.json`, `stances.json`)

| # | Key | Pad wording | Keys wording |
| ---: | :--- | :--- | :--- |
| 10 | `options.brace_style.help` | …The button is L3 on Arena (R3 if swapped); change it in Remap controls. | **Replaced by gap 5:** a whole keyboard help, not an added sentence |
| 11 | `options.struggle_push.help` | …Right stick: flick it toward them (the easiest). Face buttons: press X, Y or B (harder)… | **…Arrow keys: tap the one toward them (the easiest). Attack keys: press J, K or L (harder)…** The rest of the line as is |
| 12 | `settings.labels.struggle_push` (and `_p2`) | Right stick, Face buttons | **Gap 4:** each keyboard's own names |
| 13 | `settings.remap.helps.power` and `helps_toggle.power` | …Held (Pressed) with a face button it calls a special. | **…Held (Pressed) with J, K or I it calls a special.** |
| 14 | `stances.charging._remap_help` and `_toggle` | …Held (Pressed) with a face button it throws a special. | **…Held (Pressed) with J, K or I it throws a special.** |
| 15 | `stances.defensive._remap_help` and `_toggle` | …guard, and the face buttons check, push, reverse and counter. | **…guard, and J, K, L and I check, push, reverse and counter.** |
| 16 | `stances.manoeuvre._remap_help` and `_toggle` | …boost, and the face buttons zip in and out. | **…boost, and the attack keys zip in and out.** |

- Rows 13 to 16 show on the Remap screen, which knows which layout it's editing. Their keys should come from that layout, so templates suit them best (`{special1}`, `{special2}`, `{special3}`; `{light}`, `{heavy}`, `{signature}`, `{context}`).
- **Row 11 on a shared keyboard:** worded in gap 3, confirmed by Controls.

## The same lines on the other keyboard layouts (what the templates print)

| Action | One player | One player, swapped (`kb-solo-swapped`) | Shared, left (`kb-shared-p1`) | Shared, right (`kb-shared-p2`) |
| :--- | :--- | :--- | :--- | :--- |
| `{move}` | W A S D | the arrow keys | W A S D | I J K L |
| `{strike}` | an arrow key | a W A S D key | B and the movement key toward them (A or D) | [ and the movement key toward them (J or L) |
| `{mode}` (Energy) | Q | Q | E | O |
| `{guard}`, `{dodge}`, `{power}` | Shift, Space, E | Shift, Space, E | Shift, Space, Q | ;, full stop, / |
| `{signature}` (Big blow) | L | R | R | U |
| `{light}`, `{heavy}`, `{context}` | J, K, I | F, G, V | F, G, V | H, M, comma |
| `{brace_key}` | X | full stop | Z | ] |

So line 1 reads "Q + a W A S D key: fire back" swapped, "E + B toward them: fire back" on the shared left side, and "O + [ toward them: fire back" on the right. Shared, the strike key fires where the held movement key points. Holding the key away fires away (Controls, `docs/controls/runs/f6a728cb/`).

## Already right, or controller-only (no keyboard line needed)

- **Already have a keys line:** the settings and remap hints (`hint_keys`), the join lines (`join_key`, T), the intro skip (`intro_skip_kbd`), the remap capture (`capture_key`, Esc cancels).
- **Touch only:** row 9, "Tap a stance button…" (Full touch's tap-to-arm; no setting turns it on for keys).
- **Controller-only, never shown for keys:** Strike on the D-pad (`dpad_mirror`, the legend's "Strike (D-pad)"), the second-stick switch (`pad_right_stick`), the pad presets (`pad_preset`), "No controller found yet", the remap screen's button names (LB, RT, L3…), the touch lines.
- **Name no buttons, so they're fine as they are:** `teach_flick`, `teach_slam`, `teach_chase`, the Vanish row, and the hold or toggle style helps ("the guard control").

## UI's five gaps (2026-11-30, from wiring the park)

1. **How to play hides the Brace and Beam rows from a keyboard player.** `ui_howto.gd:182` drops every `rh_` row for a keyboard.
   - **Brace: leave it hidden.** The keyboard page's own row (`brace_key`, "Brace (press toward the blow you expect)") already says it, so row 7 is withdrawn.
   - **Beam: show it.** A keyboard player has no beam line anywhere on the page. Draw row 8 for a keyboard under the same switches (`right_hand`, `legend_beam`), with the keys line **"Beam: hold Q, hold an arrow key, let go to fire."** (template `Beam: hold {mode}, hold {strike}, let go to fire.`).
   - **On the shared halves (Controls confirmed, `docs/controls/runs/f6a728cb/`):** "Beam: hold E, hold B and the movement key toward them, let go of B to fire." The right half reads "hold O, hold [ and the movement key toward them". The key toward them is A or D on the left half, J or L on the right; holding it away fires away.
   - With no movement key held, the beam fires to the right whatever side the rival is on. That's a fault, gone to Encounter, so the line names the key toward them.
   - hud_check's "legend beam" check (`not beam_kbd`, line 1003) flips with it.
2. **Row 9 shows only on Full touch.** That's right: tap-to-arm is on only for Full touch, and no setting turns it on for a keyboard. No keyboard line, and row 9 is withdrawn (now under "Touch only").
3. **Player two's push help names none of their keys.** Replace "The same for player two when two people play…" with player two's own line, from their layout and device:
   - **Shared keyboard, right half:** "How player two pushes in a beam struggle, on the beat. Strike key: tap [ on the beat (the easiest); hold the movement key away from them to let go. Attack keys: press H, M or U (harder); the comma lets go. A change takes effect at the start of the next match. Player one's is the row above."
   - **Player two on a controller:** player one's controller text, ending "Player one's is the row above."
   - **Template:** the strike key alone for the easy push, and `{light}, {heavy} or {signature}` for the hard one, with `{context}` letting go. Player one on the shared left half gets the same shape: B, then F, G or R, with V letting go.
   - **Brace style, player 2 (`brace_style_p2.help`):** the same change, so that line names player two's keys too (gap 5's text with their keys).
   - **Confirmed by Controls, from the code:**
     - The default push is a tap of the strike key on the beat. With no movement key held it counts as toward them; with the key away held it lets go; up or down does nothing. Let go of the key between beats.
     - On "Attack keys" the push is light, heavy or Big blow, and the action key lets go.
     - Refs: `data/input/layouts.json:639` and `:766`, `sim/input/layout.gd:1153`, `sim/director/beam.gd:436` and `:474-479`, `sim/director/stick.gd:115-124`.
4. **The push choices on a keyboard** (`settings.labels.struggle_push` and `_p2`):
   - "Face buttons" becomes **"Attack keys"** on every keyboard.
   - "Right stick" becomes the strike control's own name: **"Arrow keys"** (one player), **"W A S D"** (one player, swapped), **"Strike key"** (shared).
5. **Brace style's help still opens "guard and flick the stick".** The keyboard has its own flick, a tap (`left_hand.gd` `_digital_brace`; Controls confirmed the conditions). It braces toward the tapped key when that key comes up, if:
   - the tap starts with no movement key held, so not while flying;
   - guard is still down when the key comes up;
   - the tap lasts 8 ticks or less (`timing.json` `braceTap`);
   - brace style is "Tap".
   - **One-player help:** **"Tap: while you're not moving, hold Shift and quickly tap a movement key (W A S D) toward the blow, or press X. Key only: only X braces, so tapping a movement key while you guard never braces. Change the key in Remap controls."**
   - **Template:** `Tap: while you're not moving, hold {guard} and quickly tap a movement key ({move}) toward the blow, or press {brace_key}. Key only: only {brace_key} braces, so tapping a movement key while you guard never braces. Change the key in Remap controls.`
   - **What it prints per layout** (guard + move, brace key):

     | Layout | Guard + move | Brace key |
     | :--- | :--- | :--- |
     | One player | Shift + W A S D | X |
     | Swapped | Shift + the arrow keys | full stop |
     | Shared left | Shift + W A S D | Z |
     | Shared right | ; + I J K L | ] |
   - The choices for a keyboard: "Flick" becomes **"Tap"**, and "Button only" becomes **"Key only"**.

## UI's four readings from the keyboard-gaps park (2026-11-30)

1. **Corrected.** Player two's help on a controller opens **"How player two pushes"**, like the keyboard version, not "How you push". Both players read the settings on one screen, so "you" on player two's row is ambiguous.
2. **Corrected.** Player two's brace help on a keyboard ends **"Player one's is the row above."**, like every other player-two help.
3. **Confirmed.** The swapped keyboard's push help opens "W A S D:", matching its choice's name.
4. **Corrected.** The shared keyboard's teaching line names the key to let go of: **"Hold B and the movement key toward them (A or D): beam. Let go of B to fire."** (right half: "…Let go of [ to fire."). Letting go of the movement key instead moves the aim (Controls, `docs/controls/runs/f6a728cb/`), so "Let go to fire" alone would teach the wrong release. Template: `…Let go of {strike_key} to fire.`
