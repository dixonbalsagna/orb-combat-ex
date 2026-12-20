# Beams and charges in Pile-On: the input check and the move-guide lines

Controls, 2026-12-20, for the EP's brief (Game Design, `docs/design/rulings-2026-12-20.md` section 5). **Nothing new is bound, and no input file changes.**

## The check: nothing in the input layer stops the RB layer in Pile-On

- The layout, the hub and touch never read the mode. RB with the right stick writes the same record in Pile-On as in a fight (the energy family on the strike's layer), and a held stick or a held B writes its charge the same way.
- The one Pile-On condition on a fighter's input is `sim/input/control.gd` line 9: a fighter who is out, or down, has no input. It is not about any layer.
- What refuses the beam today is the sim: `horde_sig` in `sim/director/horde.gd` and `stick.gd` (Encounter's, going with section 5). The grab stays refused.
- Read from the code. It was not tried in a Pile-On with the refusal removed, since that build does not exist yet.

## The lines (UI's file, `ui/data/mode_pages.json`; Narrative and Legal read the words)

Show them when Encounter's charge, beam and slam switches are on, not before.

| Goes with | Line |
| :--- | :--- |
| the charge | Hold the strike stick, or the big blow, to charge it: the longer the hold, the harder it sends. A hit on you spoils the charge. |
| the beam | Hold Energy and push the strike stick to fire a beam. Push fast for a quick one, hold to charge a bigger one. It costs Charge, and it never hits your partner. |
| the slam | Catch a body you sent flying and hit it again. Press the big blow, or strike down, to slam it to the ground. |

Also, in the same change:

- take `rh_beam` out of `refused_icons` (keep `context`: the grab is still refused), so the Controls page and the legend show the beam again;
- the `note` in that file says the sim refuses the beam: it no longer will.

**The signature** comes to Pile-On as the beam at its top stage, at its own price. Today it is RT with B (an interim; RT with the stick is not built), so it needs no line of its own until that changes.

## Found on the way (UI's and Legal's words, not changed here)

`ui/data/howto.json` still has rows that the Escape retirement makes wrong: the vanish ("guard and dodge together, then a direction. It is an escape."), shown only if `features.json` `vanish_live` is on (it is off); "Escape (get out of a fight)"; and on touch, "Escape: swipe up on Guard". `ui/data/hints.json` has six `escape` rows that no longer have a button. They should go with `w14-escape-retire`.
