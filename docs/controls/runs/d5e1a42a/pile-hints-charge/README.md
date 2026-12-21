# Parked: the Pile-On charge hint, and two hint corrections

Controls, 2026-12-20, on the EP's brief (Game Design `rulings-2026-12-20.md` section 5). **Lands after UI's `docs/ui/pending/pile-hints/`**, which already holds the page lines for the charge, the beam and the slam and the beam's line in the fight. This is an add-on to it, not a second set.

## The patch (all UI's files, so a grant; `git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR)

`pile-hints-charge.patch`, sha1 `6def1ecfb015` (re-cut with Narrative's line and Legal's wording, RL-442).

**Order:** `aura-step` (3 patches), `waves-row`, `pile-hints` (2), then this. All apply clean in that order on 446ddeff6 (`charge-caption` has landed).

## What the player sees

| What | Before | With the patch |
| :--- | :--- | :--- |
| In the fight, from the fourth wave, twice, never to a player who has already charged | nothing | "Hold the big blow or strike stick: charge." (keys: "Hold {signature} or {strike}: charge.") |
| The beam's line on the Pile-On page | "...Push fast for a quick one, hold to charge a bigger one. It costs Charge, and it never hits your partner." | "Hold Energy and flick the strike stick for a blast. Push and hold it to charge a beam, then let go. The longer the hold, the bigger the beam. A beam costs Charge and never hits your partner." |
| The same line on a keyboard | "Beam: hold {mode}, hold {strike}, let go to fire." | the same, then "A beam never hits your partner." (solo and shared keys; the duel's Controls page keeps its line) |
| The legend in a Pile-On | a "Signature (hold)" row (the power button with the big blow), a press the game refuses | no such row in a Pile-On; unchanged in a fight |

The old beam line was my wording and it was wrong: a flick throws a blast, not a quick beam (read from the game, below). Nothing promises the signature, because a hold at base power reaches two stages (Legal). The face press stays refused (Game Design, f37e2c9dc).

The charge line shows only with `horde.json` `charge` on. It waits for the fourth wave so it never takes the beam line's turn (waves two and three).

**Words:** the charge line and the beam line are cleared by Narrative and Legal (RL-442). The keyboard's added sentence, "A beam never hits your partner.", repeats their phrase.

## The input check: nothing in the input layer stops the RB layer in Pile-On

Run from the hub, on f37e2c9dc (Encounter's beams landed) with Orb's state, `charge` and `beams` on, and `w13` and `w14` applied: 13 checks, 0 failed (`docs/controls/runs/f37e2c9d/pile-hints-charge/`).

- The beam fires from: a pad (RB and the right stick), a pad with no right stick (RB and the D-pad), the keyboard alone, the shared keyboard's player one, and a second pad for player two.
- A flick with RB throws the quick blast, as in a fight, and it lands on the pack.
- The charge starts and releases from the big blow and from the strike stick, on a pad and on both keyboard layouts.
- Control: with `beams` off the same hold is refused (`horde_sig`).

**Not run:** a real pad, touch, the simple pad, the shared keyboard's player two, the toggle styles.

## Gates

`hud_check` 9,285 checks, 0 failed; the data job 43 steps, 0 failed; `pseudo_switch_check` passed; content screen clean. Not run: a still of the page or the legend.
