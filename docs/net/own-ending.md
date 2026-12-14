# Your own blow ends the match: what it means over a network

Netcode, 2026-12-13. **The rule itself is from reading only. What the screen shows (A and B below) has been reproduced,** one-on-one and in a Pile-On, with UI's real cards on two simulated PCs and a staged end: `lan_cards_check`'s corrected-end and missed-end rows, which fail without UI's `end-from-state`. Read on main at `2a3163453`, with Encounter's own code read in its working copy before it was parked or tested. It may still change, so it gets read again when it's parked.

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
| **A. A K.O. is shown, then taken back** | The match goes on, and the match-over card opens 3 seconds later. **The card pauses the game, so both PCs stop.** It has no Resume, Back does nothing, and Play again waits for a match that isn't over. The way out is Main menu or Quit, on either PC |
| **B. The K.O. is only in the corrected run** | The match is over, and the match-over card never opens. The pause menu still has Main menu and Quit, but not Play again, so the other PC's Play again waits |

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

## Pile-On has it today

The end of a Pile-On run has the same weakness, and **it's in the copy Orb plays** (`20c679aa`). The result card waits for the cue `horde_over`, and `DirHorde._end` sends it on the tick of the blow that ends the run. There's no gap.

| The run ends because | Can a late press change it? |
| :--- | :--- |
| **The last player goes down, or both are down** | Yes, the likeliest one. A dodge counts if pressed in the 12 ticks before the pack's blow lands, a strong block in the 8. Only the PC of the player who's already down can get it wrong |
| **The last enemy falls** | Yes, less likely. An X lands 2 ticks after its press, so the partner's PC must be 3 or more ticks behind. Y (12) and B (28) arrive in time. A strong block that fells it has no such margin |
| **Time runs out** | No. It's only a clock |

**How likely:** a press has 2 ticks (33 ms) to arrive. On a cable or steady Wi-Fi it does, and nothing is guessed. It takes a Wi-Fi spike, or the other PC hitching, at that moment. Netcode's estimate, not measured: under 1 run in 100, or a few in 100 while the old PC hitches. A saved match lists every correction (`frames.rollbacks`), so real matches can replace it.

**What each PC shows** is A and B above. In A, a run that really ends within the 3 seconds sorts itself out.

**UI's fix covers it** with two more reads from the state: the result from `S.horde.over` (1 cleared, 2 down, 3 time), and who is down from each seat's `hd.phase == 7`. The cue `horde_down` has the same weakness, and it picks the result's words.

## Play again on a wrong end

The result card can come up on a wrong end when the other PC goes quiet at the last moment: this PC waits, and the card's 3 seconds go by. If its player pressed Play again there, the press used to outlive the card. At the real end, the friend's Play again alone then started the next match.

Now (`net/lan.gd`, `net/session.gd`):
- **"Again" is sent, the next match starts and the match is saved as over only once the end is sure:** every press up to it is here (`NetSession.overFinal`). What's sure on one PC is so on the other, so a wrong one never goes across, and there's nothing to call back.
- **If the end is undone, so is the press** on this PC, and UI hears the link's state again. UI needs no new call.
- **A press on an end that stands is kept,** and goes across as soon as it's sure.

`lan_check` has rows for it on either PC, `lan_cards_check` plays it through UI's real cards, and both have a control with the rule before it (`NetLan.againLoose`).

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
