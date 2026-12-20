# A hard-hit body and a building: the body's side (plan)

For Game Design's `docs/design/rulings-2026-12-19.md` §2 (a hit body is a projectile: through, embed or bounce). Plan only. No build until Simulation's interface lands. Render only; the sim is read, never written.

## What is already drawn

- The launch's tumble: the sim spins the body and the view follows at a share of it; a launched body recovers as it lands.
- A hard stop at a building's face before it goes through or comes off it (`gc.bounce`, 15 ticks; `chain.json` `face_stop_ticks`).
- A body lodged in a tower's last building: the slump, the climb out and the stand (`lg.climb`, World's `lodge`).
- A body embedded in the ground (`ag.embed`: brace, lie, stir; Encounter's/World's `embed` event).

## The three outcomes

| Outcome | On the body | New? |
| :--- | :--- | :--- |
| Crash through | The tumble runs on unbroken through each building. Today's 15-tick stop at the face must not play. A short brace on the tick it enters (a curl, arms in; `crumple`) and the debris is VFX's. It recovers as a launched body does. | One data change: no face stop for a body going through. No new pose. |
| Embed | Held flat against the face for the lodge's seconds: limp, arms thrown back, head forward, as `lg.climb`'s slump but pressed to the wall and not standing up. Then it peels off and falls: a 10-tick slide down the face with the legs first, into the launched fall. | Two short poses: `embed_hold` and `embed_peel`, in a small wave (like `lodge1`). The standing climb isn't used. |
| Bounce | The face stop, scaled by the energy lost (the harder the bounce the shorter the hold), then the tumble on the other way. | Data only: the stop's length and the spin's flip follow the cue. |

## What I need from Simulation

One cue on each face meeting: `wall_hit` with the actor, the outcome (`through`, `embed` or `bounce`), the speed into the face and out of it, the face's side, and for an embed the hold in seconds. Without the outcome I can't tell a bounce's stop from a crash through's.

## The check, when it's built

`_test_wall_hit`: each outcome staged from the cue; no joint past its limit; the embedded body's pose stays put for the whole hold; the peel hands over to the launched fall without a jump of more than a few units; a crash through draws no stop; with the cue absent, bit for bit as today. Then stills and a clip with the buttons shown.

## Not decided

- Whether a body that embeds faces the wall or shows its back to the camera (side-on, a flat body reads best on its back). I'd pick the back, and Orb may want to see it first.
