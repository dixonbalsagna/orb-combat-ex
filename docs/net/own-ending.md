# Your own blow ends the match: what it means over a network

Netcode, 2026-12-13. **From reading only. Nothing here has been run.** Read on main at `2a3163453`, with Encounter's own code read in its working copy before it was parked or tested. It may still change, so it gets read again when it's parked.

The rule is Game Design's ([finisher-choice.md](../design/finisher-choice.md), its smallest first version), behind `data/director/interrupts.json` `ownEnding.enabled`, off on main. Against a rival who is open on the brink, a person's blow held to full ends the match itself, or the rival holds on 35 times in 100.

**In short:** both PCs agree on who won. But one PC can show a K.O. that didn't happen, or miss one that did. **So the switch stays out of any copy two PCs play until UI's fix is in** (the EP, 2026-12-13). One PC is not affected.

## Both PCs agree, by construction

| What the rule reads | Why it's the same on both |
| :--- | :--- |
| Is the winner a person? (`W.ai == null`) | In the state and its hash. It comes from the match's setup, and a takeover happens on an agreed tick. A player who leaves while charging gets the computer's finisher, on both PCs |
| The brink, the opening, the exchange's number, the time cap, the full charge | Hashed state |
| The chance to hold on | Data both PCs have, less the time, the Rallies, the winner's flow and the flee rules, which are all state |
| The roll | One draw from the match's own random stream, on the tick the blow lands |
| `DirExchange.ownWon` | Not state, and needn't be: it's cleared, set and read inside one call, so no rollback carries it over |
| The switch | `interrupts.json`'s text is in every match's data hash. A PC without it is refused at the hello, for a one-on-one too |

## The problem: what the screen says

A PC plays ahead on a guess when the other PC's press hasn't arrived. If the guess was wrong, it goes back and plays those ticks again. The state comes out right. The screen may not, because **a game draws a tick's events from its first run only** (`net/session.gd`, `_run`, the `presentOut` line).

That has never mattered for a K.O. A finisher rolls 30 to 36 ticks before its last blow (`data/combat/finishers.json`), and on a LAN a PC is never more than 8 ticks ahead (`NetLan.LAN_AHEAD`). So the result is settled before anybody sees it.

This rule rolls on the tick the blow lands. A guard, a dodge or a step that arrives late can change it. A step alone is enough: the launch planner draws once for each candidate, just before the roll, and where they stand decides the candidates.

| What happens | What that PC shows |
| :--- | :--- |
| **A. A K.O. is shown, then taken back** | The match goes on, and the match-over card opens 3 seconds later |
| **B. The K.O. is only in the corrected run** | The match is over, and the match-over card never opens |

It should be rare on a home network, where corrections are short. Either one spoils the end of a match.

## Who hears about a K.O., and how

The ones that read the state get this right by themselves. The ones that wait for the `ko` event don't.

| Who | Reads | A | B | Whose fix |
| :--- | :--- | :--- | :--- | :--- |
| The match-over card: `match_over`, `winner`, `winners`, the loser's `ko` and `out` (`ui/core/ui_event_hub.gd`) | event | Opens anyway | Never opens | **UI.** Needed first |
| The music's ending (`audio/audio_score.gd` `_over`) | state, but it stays set | The music stays ended | Right | Audio |
| Voice lines going quiet (`ui/core/narrative_barks.gd` `_hushed`) | event, and it stays set | Nobody speaks again that match | Lines carry on after the K.O. | Narrative, before they turn the lines on. They're off today (`data/narrative/live_barks.json`) |
| Toggled holds let go (`sim/input/hub.gd` `on_events`) | event | Let go once for nothing | Not let go | Controls. Small |
| The K.O. sound, flash, banner and speed panel | event | Played once for nothing | Not played | None needed |
| The K.O. shot (`render/camera/split_rig.gd`), the winner's pose, the saved match, `NetLan`'s own words | state | Right | Right | None |

**UI's fix:** for a K.O., let `match_over` follow `SimCore.ended(S)` both ways, and take the winner from the state with it. The card already waits 3 seconds and starts over when `match_over` goes off, so A then never reaches the card.

## Checks, once Encounter's patch has run

1. **Encounter's `own_ending_check`, with two additions to its network row** (routed by the EP):
   - a rival who guards and dodges just before the blow. It fails unless at least one K.O. is taken back and at least one is only in the corrected run. Today its rival only leans left and right, and nothing requires a rollback to change the ending;
   - the winner leaves while charging.
2. **Netcode's as they stand:** `trial-switches --check`, `rollback_check --setup=trial` and `--setup=pileon`, `desync_check --setup=trial`, `lan_check`. They show that nothing else moved. They can't test this rule, because their bots never reach a K.O.
3. **Netcode's new staged row,** written once the patch is parked and read again:
   - B and the right stick, each held to full against an open rival, on a good line and a bad one;
   - both PCs agree at every checkpoint, and both endings are seen;
   - a control with the switch off on one PC, which must go out of step;
   - a PC without the switch is refused at the hello;
   - `NetTrial.line()` names the switch in the log.

Already checked, without Godot: `trial-switches --check` in a scratch copy with Encounter's data and both grants knows all 21 rows. Without Netcode's line it fails on `own_ending`, so that line and Tools' row land together, after or with Encounter's patch.
