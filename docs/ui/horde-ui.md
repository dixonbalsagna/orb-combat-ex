# Horde in the game's screens (UI & UX, 2026-12-06; the EP's brief; Simulation's `horde-first-size`)

**For Orb's build only, behind Simulation's horde switch** (`data/fight/horde.json` `enabled`, off on main). With the switch off nothing here shows: the mode list reads "Horde" and "Coming" as it does today.

## What a player sees, with the switch on

- **The mode list** has the mode ready, with Narrative's words (Legal passed them, RL-378): the name **"Pile-On"** (a placeholder: Orb picks; it is one word, `prompt.horde_label` in `ui/data/terms.json`) and "Clear eight waves of weaker fighters, alone or with a friend."
- **Setup:** the same page as against the computer (your device and fighter, the computer's level, the boxes). Its second fighter row reads "Player 2 fighter" (a second player may join the run). Start sends the match with `mode: "horde"` and one player; a second player joins as in any one-player match, and the sim's join cue does the rest.
- **The wave banner**, on each `horde_wave`: **WAVE n OF 8**, and **LAST WAVE** on the last. The total is the data's number of waves.
- **Player two's control legend sits under their plate**, in two columns, while both play on this screen (`docs/ui/hud-spec.md` section 91).
- **One player or two, on the setup page** (the EP, 2026-12-13). Pile-On's page has a players row (`1`, `2`), with the same control choices for player two as Two players, one PC; with two, both are in from the first tick. Both players' rows stand together, then the level (which shapes the pack, for one player or two), then the planet size. Player two's fighter is listed with one player too, because a second player who joins mid-run plays it; the card then says how they join. The card's "Against" is the pack. Choosing Pile-On again keeps the number.
- **An away place shows nothing.** A seat nobody plays (or a player who left) and a pack place with no body in it are parked far above the fight, so UI draws none of what belongs to them: no plate, no legend, no prompt row, no YOU mark, no distance pointer (with a seat away there is no rival to point at) and no edge marker for the camera's list of bodies left out. A pack body's marker shows from its arrival, stays while it flies after a launch, and goes when it is dropped or lands. In a match with no horde cue (every other match) nothing changes: all of it is read from `hub.horde`, which is empty until a horde cue arrives.
- **Five bodies, two columns.** Wound cards and bark lanes belong to the two seats. A pack body has no card column (its wound cards are not drawn), and a line it spoke would show in the second lane. The world card draws as in any match.
- **A shot with nobody to shoot at** (the kept target, Encounter's `w11-kept-target`, behind its own switch): the sim refuses the press and sends `press_refused` with source `horde_none`. It says **No target** in the refusal words' place (the legend's teaching row, 1.5 s, the first three times per match, never over a fighter), through `prompt.refuse_horde_none`. A placeholder: Legal reads it.
- **A change of target** has one caption, **New target**, with Captions on: it rides Audio's change knock (the voice class `horde.target`), so it shows only when that sound plays, and Audio's own limit (one knock in 30 ticks a player) is its limit. The sim's `horde_target` cue draws nothing by itself, and `horde_blow` `air` from `kept` has no line (the spec: no whiff, no `[miss]`). The rule is in `ui/data/sound_captions.json`, on Audio's class `horde.target` (Audio's data has it, 8c330dffc); `hud_check` checks it like every other rule. When the target falls and nobody takes its place, the same knock comes as `horde.target.gone` and the line says **Target gone**, in the same place. Nothing is drawn on a fighter for a target.
- **The result card** on `horde_over` (the match-over card that exists, with its usual other lines), the headline as its title and one line under it:

| Ending | Headline | Line under it |
| :--- | :--- | :--- |
| Wave 8 cleared, one player | Wave 8 cleared | You cleared all eight waves. |
| Cleared, two players, both up | Wave 8 cleared | You cleared all eight together. |
| Cleared, two, one down at the end | Wave 8 cleared | {name} was down, and shares the win. |
| Everyone down, one player | Down in wave {n} | You were down before the wave ended. |
| Everyone down, two | Down in wave {n} | Both of you were down in wave {n}. |
| The 12:00 backstop | Time | Twelve minutes are up. The run stops here. |

"Eight" and "8" follow the data. A player who left before the end counts as not there; one who was down and got up counts as up. Play again and Main menu are the card's usual two.

## Flight slots: a felled body flies on (Simulation's fall-flight, 2026-12-11)

Behind `data/fight/horde.json` `flight.enabled` (off). With it on, Pile-On has nine fighter slots, and a felled body leaves its place for slot 5 to 8 on cue `horde_carry` (`docs/sim/fall-flight-api.md`). Off, no cue is sent and nothing here changes.

- **What the HUD holds goes with the body:** its model (everything remembered about it), its cards, a line it is speaking and its timers move to the flight slot, before the rest of that tick's events are read.
- **A flight slot gets no plate and no edge marker.** Today a launched body outside the frame has a numbered marker; once it moves to a flight slot the marker goes, since its place's number belongs to the next body and there is no sixth to ninth enemy to number.
- **The globe map, the target words, the captions, the wave banner and the result card** read the two players only, so nine slots change nothing there. The planet strip (off while the minimal HUD is on) leaves a free flight slot out.

## The banner and the roof dip (2026-12-11)

The camera keeps the fighters under the banner (the layout's `clear_zone`). Camera's roof look, for about half a second after a rooftop send, eases the view down and takes the player up into the top of the picture, so the words WAVE n OF 8 sat over the figure (Rendering's roof-look record, ticks 121 to 145). The fix is UI's, so the camera gains no reason to move:

- **The words give way, once, and they are always read for a second.** While a player's body (`UiHints.body_box` from the host's anchors: the two seats, while they are in) meets the rectangle the words fill (`UiCenter.banner_box`), the wave banner is handled by how long it has been shown. The HUD sets `hub.banner_covered`; every change is a clean cut, never a fade, a slide or a plate.
  - **In its first second** the banner is not drawn and its clock waits (as for a world card), from the first frame a body is in its place. `BANNER_CLEAR_HOLD` (0.3 s) after the body has left it comes back with its whole 2.4 s to run. It is held back at most once: if the body crosses it again it stays (it was not read yet).
  - **After it has been shown for a second** (`BANNER_READ_MIN`) a body in its place ends it at once. It does not come back. This is the case Camera's roof look makes (the player rides up under the words about 1.8 s into the banner), so the words are cut short rather than left over the figure.
  - Either way the banner is shown for at least a second in total.
  - **The slot stays taken after a cut.** The slot is the banner's place, shared with the hint line and the beam chip. After a cut the hub keeps `banner_cut` (the words' text) until the body has been clear of that place for `BANNER_CLEAR_HOLD`, and `banner_slot_held()` is true meanwhile: the hint line (`UiReads.hint_sig`) waits, so a filled plate does not take the place over the body. A hint that is already up when no banner is, and a body moving into it, is as it was.
- **Never dropped unread.** A banner held back waits as long as the body stays and shows as soon as the place is clear, so WAVE n OF 8 and LAST WAVE are always shown for at least a second.
- **Only Pile-On's wave banner, only the players.** The banner carries `cover`; CHAIN, TIER and the rest are drawn as ever. The pack's bodies do not hold it back (`banner_cover_any` is the measuring switch that counts them).
- **What does not change.** Size, place, colour and time of the words; the result cards, the plates and the layout; the sim and the camera.

## How it reads the sim (read only)

`horde_wave` (text: the wave), `horde_down` and `horde_up` (actor), `horde_arrive` (actor: the pack body) and `horde_fall` (actor; text `dropped`, `sent` or `launched`: a sent or launched body is away at its second `sent`, when it lands), `horde_over` (text: `cleared`, `down` or `time`), `horde_carry` (actor: the flight slot; text: the place left). The other horde cues are for the picture and the sound. UI adds nothing to the sim and hashes nothing.

**Which bodies are in** (the two seats and the pack's places and flight slots) is read from the sim's state, not from cues: `UiSimBridge.patch` passes each body's away flag (`fighters[i].out`) to `hub.set_horde_in` every time, so a rollback or a late join cannot leave a plate or a marker wrong. `horde_join` and `horde_leave` mark only a seat that changes during a run, so a two-player Start sends neither. The "joined" and "left" note follows the seat's computer flag, as before.

## The one thing outside `ui/`

`render/core/main.gd` has to put `"horde": true` in the match's setup when the menu's choice is the horde mode (`horde-ui-grant.patch`, Rendering's file): remembered for New match and Play again, like the computer's level. Without it Start would play an ordinary match.

## Not here

The knocked-out count (Orb's question 7), the join note, and how the pack is drawn and the away seat is left out of the picture (Rendering, Camera, VFX). The wave line and card words are the ones Legal passed; any other horde word is not in `ui/data`.
