# Parked: Pile-On lines for the juggle, the slam, the charge and the beam

UI & UX, 2026-12-20, on the EP's brief (Game Design `rulings-2026-12-20.md` sections 2 and 5; Controls' `pile-on-beams-and-charges.md`). **Lands after `aura-step` and `waves-row`** (the page fix is already on main). Nothing shows until Encounter's switches are in `data/fight/horde.json`: `juggle`, `charge`, `beams` (each `{"enabled": true}`).

## The patches (`git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR; both together)

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `pile-hints.patch` | UI | the page lines, the three lines in the fight, the beam no longer "refused", checks, pseudo-locale | 05121b72d27c |
| `grant-tools-schema.patch` | **Tools (a grant)** | `ui-mode-pages.schema.json` allows `needs`, `keys`, `text_juggle`, `text_waves`; without it the validator fails | 2452165e52df |

## What the player sees

**On the Pile-On page:** Controls' three lines (slam, charge, beam), in keys on a keyboard; none on touch. With juggling on, "a light blow drops a weak one" becomes "A beaten one goes flying: a light blow pops it up, a heavy blow sends it far." With the host's wave count, the first line names no count. The Controls page and the legend show the beam again.

**In the fight,** each a few times and then not again. A line still on screen is not counted again, so a quick combo is one showing.

| When | The line |
| :--- | :--- |
| the player's blow sends a body flying (`horde_break`), first two | "Hit it again while it's in the air." |
| the player hits one in the air (`horde_juggle`), until they have slammed once (up to three) | "Slam it: the big blow, or strike down." (keys: "Slam it: {signature}, or strike down.") |
| the second wave, with beams on (two runs) | "Energy + strike stick: beam." (keys: "{mode} + {strike}: beam.") |

`horde_slam` marks the slam learned and takes its line down.

## Encounter's cues

The broken body stays the event's `actor`; the hitting player is read from `attacker` (0 or 1, -1 when nobody did). The field reaches the HUD from a real `FxEvent` (checked).

## Gates

`hud_check` 9,280, 0 failed; `frame_cost_check` 14, 0 failed; validate 0 errors with the grant; data job one step fails, the same one main's copy fails in a scratch tree. Not run: a still of the page, Orb's state, a real fight with the cues (Encounter's are not on main).

## New words (cleared, RL-435; QA tries each line with its switch on)

The three page lines (Controls' wording) and their keyboard forms; the two changed page lines; the three lines in the fight.
