# The partner inset: accessibility read (2026-12-20)

Accessibility and Localization, for the EP before Camera builds. Read of `docs/design/rulings-2026-12-20.md` section 8 against the checklist. Paper only: nothing built, nothing run, nothing seen on screen.

**Verdict:** the design is sound for accessibility. It starts calm (a hard wipe, no fade, a still under Reduce flashing, a switch and a setting, never starts a swing itself, no press needed in time). Seven changes before it is built.

## Changes

1. **Colour must not be the only way to tell whose it is.** The border is the partner's lane colour, and lane colours change with the Color-blind mode (`UiLook.lane`; checklist V6, V7). Add the partner's name in the frame (a plate-style label, 14 px at least, follows Text size, never cut with "..."), and keep the frame's end-of-strip position as the second cue. Same rule as the planet map's marks.
2. **It follows Panel cut-ins.** `camera_panels` already has Full, Still and Off (checklist M6). The inset obeys it: Off means no inset, Still means a still, and when this and the new setting disagree the calmer one wins. Say so in the setting's help.
3. **The setting.** Default **All** is right (it is information, not an effect). Put it beside Panel cut-ins, with the same help style, and list the row only while `partnerInset` is on and the mode has a partner (online, LAN): no row that does nothing (C14).
4. **A refusal must not go silent.** The flash register can refuse an inset. Then the stakes moments (knock-out, last stand, beam struggle, nearly beaten) must still reach the player by their cue sound and caption line below. Otherwise a calm-settings player is the one who is never told their partner is going down.
5. **Words for the cues (checklist H2, H3).** Add caption lines (`docs/ui/sound-captions.md`, Captions setting) for the two new sounds: one for a stakes opening, one for an awesome one, each naming the partner ("{name}: needs you", "{name}: big moment"). A caption line stays up at least 3 s even when the inset holds 1.4 or 2 s, since it is the reading channel. The horde's "{name}: down" already exists (priority 96); do not say it twice.
6. **Reading time.** The shot needs no words, so 1.4 s (knock-out) and 2 s (awesome) are fine for seeing it, not for working out whose. Under Reduced motion or Panel cut-ins Still, hold every inset at least 3 s: a still has no motion to follow and nothing to hurry for. Keeps the "at most one change a second" rule.
7. **The Up glyph** is the player's own binding (C1 to C3, C5): a shape and a word (Up, with the key or button), per device, and it follows a remap. How to play gets one line for it (UI; Legal sees the words).

## For the flash read (not mine to rule; routed through the EP)

- The inset is a bright area opening in 0.08 s. A stage-6 beam in a city may be on screen and in the inset together: count their areas summed (RL-318's limits), not each alone. It belongs in the candidate's locked-mode clips.
- Reduce flashing is on by default, so most players get the still: the still is the default look, and Orb's taste applies to it (note `reduced-is-default-look`).

## Checklist

Add row **M8**: Partner inset follows Panel cut-ins and Reduce flashing, name and lane colour in the frame, caption and cue for each of its two kinds. Mark UNPROVEN until built, then by a QA read with all four Color-blind modes and Larger text.

## Not checked

Everything: it is a plan. Colour-vision legibility of the frame is not yet simulated; no person has seen it.
