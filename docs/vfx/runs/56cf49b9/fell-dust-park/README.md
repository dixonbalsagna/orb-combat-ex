# fell-dust: a knock-out's dust and streaks are drawn where the body fell

VFX, 2026-12-11. Render only. Built on e0f4755b4 (applies on 56cf49b9). Apply: `git apply docs/vfx/pending/fell-dust/apply.patch`.

## The fault

The horde's fall marks (one puff of dust and three short low streaks) are made on `horde_fall`. The cue carries no position, and the sim parks the body 389 body heights overhead in the same tick (`_away`). VFX read the body after the park, so:

- a light drop's marks were laid up there;
- so were the marks of every sent or launched body's landing (a launch's own cue adds nothing, by design; the landing sends `horde_fall` again as `sent`);
- only a medium's first cue, the send, with the body still in the fight, showed.

In a driven Pile-On (3 seeds, 7,200 ticks): 186 parked knock-outs (72 drops, 114 landings), all laid out of sight. effects_check missed it because it fed the cue with the body in place.

## The fix

- `horde.gd` remembers where each pack body stood at the end of every tick it was in the fight, and a fall with its body parked is laid there. That is the place Rendering leaves the fallen body's picture (`sim_host` `_horde_events`: the last tick's capture), so the marks sit on the body. A body still in the fight is read as it is, as before. A body never seen standing (felled the tick it came) is marked on the ground under it.
- The streaks are drawn at the body's own depth (`shots_view.gd`), not the plane's.
- On a carry the two remembered places **change over**, not move or drop. Unlike the effects of carry-fx, this state is read by the carry tick's own events: a body that landed in the flight slot on the same tick is named for the place by the sim.
- `docs/vfx/horde-fx.md` says so.

## What you see

A faint grey puff and thin pale streaks on the fallen body: for a light knock-out, and for a heavy landing on top of the world's own landing dust. No flash, no disc, nothing over a fighter. The stills show fighters, so they are not in the repo (VFX's scratch folder, `fell-dust-pair.png`).

## Checks

See docs/vfx/runs/56cf49b9/fell-dust.txt. In short:

- `effects_check`: 1375 ok, 0 fail, 0 script errors. The new section ("horde: a knock-out's dust is where the body fell, though the sim has parked it by then") uses the sim's own `_away`, `_fell` and a stepped sim, so the cue arrives with the body parked.
- Control: with the old read and no swap, 6 of its 8 rows fail (the marks 389 body heights up).
- A staged pair, both flash modes, before and after: PASS in all four (general 1, red 0, area 1, 2 s memory 1, no dips).
