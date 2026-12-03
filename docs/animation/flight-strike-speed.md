# Flight strikes over 3 body heights a tick (Animation, 2026-12-03)

For QA's note in `docs/qa/readings/batch-regressions-2026-12-03.md` (36 of 1,920 on the way in, up to 4.8 bh; 2 on the way out, up to 5.4). The rule is the creative rulebook's **m02**: the way in and out each at least 4 ticks, drawn positions at most 3 bh apart.

**Does it look like a teleport? No, in the case staged.** From 12 bh at a still rival, the body is drawn on every frame in a flying pose, the camera follows, and the streak joins start to end. It reads as a very fast dash. Still: `private-img/flight-strike-speed/12bh.png` (not in git).

**Which should give: the strike.** Keep the rule's number.

**Why it happens, even with the rival still:** `_fsGo` (`sim/director/zip.gd`) plans `n = ceil(bh / 3)`, at least 4, and ends the straight rush at `S.T + n * DT`. The body then **moves on only n - 1 ticks**: in the staged case 4 were planned, it moved on 3, at **3.74 bh** each (gap 12.0 to 0.77). So any strike planned near the cap goes over it with nobody doing anything. The arc's loop ends half a tick later (`SimFighter.loopRush`) and gets its n steps.

**For Encounter:** give the straight way in its n moving ticks (end half a tick past the last step, as the loop does). At 12 bh that is 11.2 bh over 4 ticks, 2.8 each. It makes the way in one tick longer, so it is a sim change with a golden move.

**What would be left:** a rival moving away stretches each step (QA saw him at about 0.8 bh a tick). I would accept that rather than re-plan mid-flight: the rule is about the planned way, and the camera moves with the chase. If QA's re-read after the fix still shows steps far over 4 bh, look again.

**Not seen:** the moving-rival case on screen (my staging of it did not start a strike), the way out, arcs, and split screen.
