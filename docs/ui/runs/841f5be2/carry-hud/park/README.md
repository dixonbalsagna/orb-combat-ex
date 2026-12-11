# carry-hud: the HUD with Pile-On's flight slots (UI & UX, 2026-12-11)

For Simulation's fall-flight (63e7e4eab; `docs/sim/fall-flight-api.md`). One patch, `carry-hud.patch`, all in UI's paths. No new words, no data change, no grant. Behind `data/fight/horde.json` `flight.enabled`: off, no `horde_carry` cue is sent and the match has five slots, so the screen is as before.

## What was wrong with nine slots

1. Nothing moved the HUD's memory of a felled body when it changed slot: its model, cards, spoken line and timers stayed in the place, and the next body inherited them. The same tick's events, which the sim has already renamed to the new slot, landed on a spare.
2. The edge markers' skip list stopped at slot 7, so a free slot 8 could draw a marker. A flying felled body also got a marker numbered 4 to 7.
3. The planet strip (off while the minimal HUD is on) would have drawn the four parked slots.

## What the patch does

- `UiEventHub.consume_all` moves the body's state before it reads the batch; one event at a time works too. `horde_carry` then marks the place empty and the flight slot flying.
- A flight slot gets no plate (as before) and no edge marker.
- `strip_data` leaves a free flight slot out.

## Checked and unchanged

Plates, silhouettes, the globe map's marks and lines, the target words, the captions, the wave banner, the result cards, the legends and prompts, and the count of people playing: all read the two seats only, or treat slots 2 and up alike. A real nine-slot match is in `hud_check` for this.

## One choice to confirm

Today a launched weak enemy outside the frame has a numbered marker. With the switch on, the marker goes the moment it moves to its flight slot (the fall's own tick): its place's number belongs to the replacement, and there is no sixth to ninth enemy to number. A marker for a felled body would need its own shape.

## Runs

`runs/` has the output. `hud_check` runs with `flight.enabled` as committed (off) and with it set on; `negative-control.txt` is the horde rows with the fix taken out.

## Apply

```
git apply docs/ui/pending/carry-hud/carry-hud.patch
```
