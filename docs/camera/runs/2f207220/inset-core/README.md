# inset-core: the partner inset, Camera's part (2026-12-20)

Game Design's rulings-2026-12-20 §8 (with Orb's show-offs) and docs/camera/partner-inset-plan.md: online and on LAN, your partner's big moments in the strip, as its `partner` kind. It's behind `partnerInset` (data/camera/swing.json pieces, off on main) and acts only with a network seat (net-seat, landed).

## The change

`inset-core.patch` (Camera's):
- `render/camera/split_rig.gd`: `_pi_tick` and its helpers. It's called each tick after the strip's own update, and returns at once with the switch off, with no network seat, outside a Pile-On, or with the setting off.
  - **Scoring.** The rows whose cues exist today:
    - stakes: a knock-out (`horde_down`), the last stand beginning (`DirHorde.stage` reaching 3), a beam struggle beginning (`S.game.clash`), and under a fifth with a blow winding up at them (`horde_wind` on the partner's keys);
    - awesome: a transformation (`tier_up`, 5) and a slam ending a juggle of 5 or more catches (`horde_slam`, 3);
    - show-off: any other slam (2).
    - The rows that need new cues (the stage-6 beam or signature breaking 5, the big launch, charged blows, heavy breaks) wait on Encounter's `horde_break` attacker and source, and on the charge level of a landed blow.
    - Online and on LAN the moments come from the host's confirmed records (`net_moments`, Netcode's `host.net_moments()` handed in once a frame); off the network the inset never opens.
  - **The waits:** stakes 6 s apart, ignoring every other wait; awesome 20 s after an awesome; show-off 10 s after a show-off or awesome; any two non-stakes 4 s apart. A higher row within 0.5 s replaces the running one.
  - **Holding back:**
    - the moment is in your picture: the partner and the point (a struggle's meeting point) within 5% of your screen, now or 0.1 s on;
    - you're busy: your struggle, a cinematic, your last stand, or your own strip, which always comes first and shuts it at once. A stakes moment waits up to 1 s for that to end;
    - there's no room: no band stays clear of you, and of every pack body within your lunge's reach, by 6% of the height for 0.4 s ahead.
    - A passing inset opens on the next tick, once the frame drawn since agrees (one tick, so it never opens on a moment that just came into your picture).
  - **The hold:** show-off 1.5 s; awesome 2 s; a knock-out 1.4 s; other stakes as long as they last, from 1.5 to 5 s. It ends early, by the wipe, when the moment comes into your picture, when you get busy, or when a fighter of your fight will be in its band within 0.3 s. Once it ends, nothing holds it open again.
  - **Never over a fighter, the last resort.** If a fighter of your fight would be under the strip within two ticks anyway (one that crosses it while its wipe is already shutting, after every look-ahead has passed), it goes at once, hard-edged, as the strip's replace does: no fade, no dissolve. That's counted in `inset_cuts`.
  - **The shot and the place:** the strip's own camera on the partner (their body, not the rig's roster), with its slow push, or a still under Reduce flashing. It sits in the band away from your fight, at the end nearer your partner the shortest way round, 2% in from the edge.
  - **The frame** adds `moment` (stakes, awesome, show-off), `partner_slot`, `end` (-1 or 1) and `up_hold` (false until the Up park).
  - **`inset_cues`:** each tick's [kind, partner_slot] list for the host's `AudioCues.partner_inset(S, kind, partner_slot)` and UI's caption. It lists every stakes moment not in your picture, inset or not, and awesome when its inset opens.
  - `inset_mode`: "all", "big" (no show-offs), "stakes" or "off" (UI's setting, passed in).
- `render/camera/camera_params.gd`: the `PINSET_*` numbers, §8's first values.
- `data/camera/swing.json`: `partnerInset: false` and its note.
- `render/camera/tests/partner_inset_read.gd` (new): the reading below. It isn't a CI check.

`grant-tools-schema.patch` (**Tools'**): `partnerInset` in `tools/schemas/camera-swing.schema.json`.

Both are against c908b7409; they apply, with 0 CR.

## What's still owed

- **The host and UI's side:**
  - hand `net_moments` in once a frame;
  - call `AudioCues` from `inset_cues`;
  - pass the setting;
  - keep the compositor attached online (Rendering's warm follower draws the live view);
  - a trial row for Orb's build.
- **The new cues' rows** (inset-cues), and the Up hold (inset-up, after §9.7's swing).
- **The look gate:** stills of an inset from the web build need a capture hook word that sets a network seat (Rendering's flash_capture). Both flash modes: no flash clip plays a network match, so none changes.
- **The last resort's rate:** with player two forced low every 15 s it was used twice in 8 minutes, both times on a shut already under way; never in the normal read. The strip over a fighter reads 0 in both.

## Records

See `results.txt`.
