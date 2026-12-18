# Clicking the sticks to choose who you hit: three layouts to pick from

Controls, 2026-12-18, for the EP's brief of the same day (Orb's idea: click a stick to cycle targets, pick the nearest enemy, or switch auto-targeting, or all three with both clicks). **A proposal: nothing is built.** Read from main 70e2ae7ad and the parked target-actions work. The right stick stays attacks only (Orb, 28 Oct, and again 18 Dec): nothing here uses it except, in layout 1 only, its click.

## In plain words (for Orb)

Three things a click could do:

- **Next target.** Your target jumps to the next enemy round the ring (the one further right, wrapping). Your fighter turns to them, the picture eases over, they square up to you, one short sound from their side and one soft tap on your pad. Nothing is drawn over anyone, nothing fades.
- **Nearest.** Your target becomes the nearest enemy, in front first. The same turn, sound and tap.
- **Auto-target on or off.** On is how the game works now: it picks for you when you have no target, follows where you point, and picks someone near when your target falls. Off is "locked": you choose every target yourself; when yours falls you have none until you click, and a press with no target swings at the air and turns you. A sound and tap tell you which way it went (two quick taps for on, one slow tap for off).

Three layouts (on a pad; **the clicks follow the sticks, so the left-handed swap carries them over**):

| | Move-stick click (L3) | Attack-stick click (R3) | Both clicks together | What it costs you |
| :--- | :--- | :--- | :--- | :--- |
| **1. Your words, as written** | Next target | Nearest | Auto-target on/off | **Escape loses R3** and needs a new home |
| **2. Keep Escape (my pick)** | Next target | Escape, as now | Nearest | Auto-target is not a click: a setting and a key |
| **3. Everything on the left click** | Tap: next target. A quick second tap: nearest | Escape, as now | Auto-target on/off | A second tap within 0.3 s re-picks after the first has already turned you |

**Why I pick 2:** L3 is free today and sits under the steering thumb, away from the flicking one. Both clicks together cannot happen by accident, which suits "nearest" (a deliberate reset you use now and then). Auto-target is the least-used of the three, so it can live in the settings. If you want all three on the sticks, 3 gets there without moving Escape.

**Why not R3 on its own for targets (layout 1):** a hard right-stick flick can click R3 by accident, and a surprise target is what you asked us to remove. The click would be ignored while the stick is pushed, and R3 is also Escape today (below). Layout 1 is possible; it costs Escape's place.

Three questions for you: which layout; should your partner be one more stop when you click next (today they are not: they stay on the D-pad's down press); and in a one-on-one, should the clicks do nothing silently (my pick, because there is only one enemy to pick).

## What the clicks do today

| Control | Today |
| :--- | :--- |
| L3, the move stick's click | **Nothing.** It was Brace once; the first-press ruling unbound it (`data/input/layouts.json`) |
| R3, the attack stick's click | **Escape** on Arena and the Simple pad. In Pile-On Escape also drops your target (`sim/director/horde.gd`, `escape`) |
| L3 + R3 | **Nothing.** The old transform alternative was dropped; Transform is LT + RT |
| D-pad | free unless "Strike on the D-pad" is on; the parked target actions put previous, next, partner and call on it |
| Left-handed swap | swaps the sticks and their clicks (`sim/input/swap.gd`), so Escape follows the attack stick |

## The same choices from settings and keyboard

- **Remap controls** lists every action and lets a player move it to any single control. Both clicks together is a chord and chords are fixed rows, so layout 2 and 3's both-click is a default a player can turn off, not move.
- **Settings:** one row per player, "Stick clicks: On / Off", so a player who dislikes them keeps Escape and loses nothing; and "Auto-target: On / Off" (the same kind of row as Target tap). In a one-on-one both rows are greyed.
- **Keyboard** (first picks, all rebindable): next target O, previous U (the parked work's keys); nearest **Z**; auto-target on/off **X**. Shared keyboard: left player 1 / C for previous and next, Z for nearest, B for auto-target; right player 8 / 9, Minus for nearest, Equal for auto-target. The solo keyboards already keep C or the apostrophe for Escape.
- **Touch:** nothing (mobile is parked, ADR 0011). **Simple pad:** the same clicks, L3 is free there too. **Pads:** every common pad, the Steam Deck included, has both clicks.

## What each mode needs

| Mode | Next | Nearest | Auto-target |
| :--- | :--- | :--- | :--- |
| One on one (Versus, Solo) | one enemy: nothing happens, **silently** (the parked refusal knock would buzz on every stray click) | the same | row greyed; no effect |
| Team Battle | the other enemy | nearest of the two | on keeps today's ease across to the other fight once yours is won; off keeps you on nobody until you click |
| Pile-On | every enemy in the fight, round the ring | nearest in front first, within the leash | the full on / locked rule above; needs Game Design's ruling on what a fall and a press with no target do when off |

## Clashes

1. **R3 is Escape** (layout 1 only). Its old alternative, LB with LT within 6 ticks, clashes with raising Guard then dodge-cancelling (`agency-input.md`); the new home has to be chosen.
2. **Accidental R3 clicks** from a hard flick (layout 1): a click made with the right stick pushed past about a third is ignored.
3. **The left click wobbles the steering.** Pressing a stick in nudges its reading. Controls would hold the move stick's reading from just before the click for about 4 ticks (the claw rule already keeps a stick push 6 ticks for the D-pad). **Not tried on a real pad.**
4. **Both clicks need both thumbs at once** for about a tenth of a second: fine for "nearest" or a toggle, not for a move you want in a fight.
5. **Back and D-pad chords** of the parked target actions: no clash; they stay as they are.
6. **The two-pad checklist and the pad packet** need three rows each.

## What it would cost to build

Rough sizes, mine, not measured.

| Piece | Owner | Size |
| :--- | :--- | :--- |
| Four target actions on the D-pad and keys, a switch, 333 checks: **built and parked** (`docs/controls/pending/w12-target-actions/`). Its main patch, the two schema grants and the Netcode line still apply to main; the Simulation patch (the input record) and the chosen-tap patch no longer do and need a re-cut | Controls | half a day |
| The click bindings, the both-click chord, the rest-stick and wobble rules, nearest and auto-target as actions, a switch (`targetClicks`, off), tests | Controls | about a day for layout 2; layout 1 adds Escape's new home and its tests; layout 3 adds the double-tap timing |
| Input record: the parked actions take 4 of the last 5 bits; two more do not fit. Re-cut as one 3-bit command plus one level bit for auto-target | Simulation, Netcode | small lines, held patches re-cut |
| Nearest = the existing "near" pick on demand; auto off = the four automatic picks switched off by data; check rows | Encounter | about a day |
| What a fall and a press with no target do when auto is off | Game Design | one ruling |
| Schema grants; a label for each action and the two settings rows | Tools, UI | small |
| One host line for the auto-target setting, as Target tap has | Rendering | one line |
| The turn, sound and tap for a click's change: the same as every chosen change. The toggle's two taps are one new pair | Animation, Audio, Controls | reused, plus one pair |

**Order I would build in:** land the four target actions first (they are the same actions on the D-pad and keys, and need no layout choice), then the clicks of the layout Orb picks behind `targetClicks`. A look at the picture, if any, follows the look gate: nothing here adds a marker or a fade.

**Not done:** nothing is built or run, and no real pad was tried. I also tried to count how often Orb clicked R3 in the saved first plays to size the accidental-click risk; the saved record did not decode, so there is no number.
