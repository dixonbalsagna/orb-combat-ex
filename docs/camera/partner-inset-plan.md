# The partner inset: Camera's plan (2026-12-20)

For Game Design's rulings-2026-12-20 §8 (Orb's picture-in-picture). Camera owns the scoring, holding back, the hold, the shot and the placement, as the strip's `partner` kind, behind the `partnerInset` switch (off on main).

## Where it lives

- **The strip.** `split_rig`'s panel cut-in (`_panel_request`, `_panel_band`, `_panel_frame`) gets a fifth way in: `partner`.
  - Its frame is what the compositor draws today: rect, band, slant, the inset camera, open, still.
  - It adds `partner_slot`, `moment` ("stakes" or "awesome") and `up_hold`, for UI's border colour and Up glyph.
- **The seat.** It uses `net_seat` (docs/camera/pending/net-seat): the partner is the other seat. With `net_seat` at -1 (local play) the partner's half is on your screen, so it never opens.
- **The rig only reads the sim.** Every rule is render-side; the same match with and without the inset hashes the same.

## Cues from the sim (what the table reads)

| §8 moment | What the rig reads | Exists? |
| :--- | :--- | :--- |
| Knocked out | `horde_down` cue, actor = the partner's seat | yes |
| Their last stand begins | `DirHorde.stage(P)` reaching 3 (state, read each tick) | yes (read) |
| In a beam struggle | `S.game.clash` with the partner in it | yes (read) |
| Under a fifth, a blow winding up at them | the partner's `hd.worn` / hp under 0.2, and a `horde_wind` cue whose keys are the partner's | yes |
| A transformation | `tier_up` for the partner | yes |
| A stage-6 beam or the signature, breaking 5 or more | `horde_break` cues counted per beam | **needs** the breaker's seat and the source (beam stage, signature) on `horde_break` |
| A big launch: a level-3 break, a wall slam, a ladder through a building | `horde_break` with weight 3 and the breaker's seat; a wall slam and a ladder in Pile-On | **needs** the breaker's seat on `horde_break`; a cue for a juggle body's wall rebound and for a ladder (or a name if one exists) |
| A slam that ends a juggle of 5+ catches | `horde_slam` cue (attacker set) and the body's `jug.sends` at the cue | yes |

**Asks (Encounter, Simulation):** cues only, nothing hashed.
- `horde_break` carries `attacker` (the seat) and `source` (`blow`, `beam6`, `signature`).
- A cue when a juggled body rebounds off a wall face, and when one is laddered through a building (names theirs).

## Audio and Netcode

- When the strip opens a `partner` inset, the host calls `AudioCues.partner_inset(S, kind, partner_slot)`, with kind `"stakes"` or `"awesome"`. That's Audio's proposal (docs/audio/partner-inset-plan.md), and the rig reports both in its frame.
- **Online:** the rig scores only moments from confirmed ticks. Netcode hands the rig the confirmed tick's events (or a flag on each event), and the rig never opens or shuts an inset on a predicted one. The seam is Netcode's to name. Until then the rule runs on LAN's own ticks, which are confirmed.

## The order of parks

1. **net-seat** (parked): one picture per PC, never a split.
2. **inset-core** (Camera), behind `partnerInset`:
   - the scoring table, the waits (20 s awesome, 6 s stakes) and the half-second pick;
   - holding back (in your picture; you're busy, with stakes waiting 1 s; no room);
   - the hold (awesome 2 s; stakes 1.5 to 5 s, a knock-out 1.4 s; ending early);
   - the placement (the band away from your fight, at the end nearer your partner the shortest way round, never over you, your enemy or a pack body within your lunge's reach);
   - the shot (the strip's own camera on the moment's point, its slow push);
   - the setting read ("all / stakes only / off", UI's, passed in as the strip's mode is).
   - Uses only the cues that exist; the rows that need new cues wait.
3. **inset-cues**: the scoring rows for the new cues, when Encounter or Simulation land them.
4. **inset-up**: a tap of Up while it's open holds it until the swing ends. Waits on §9.7's swing (Simulation's step 1).
5. **The rings by distance online** (§8 reading §9.7): with the ring work.

Each park: the look gate, both flash modes, Camera's checks in both states.

## What I can test headless

A reading, `render/camera/tests/partner_inset_read.gd`. Two rigs on one sim, one with `net_seat` 0 and one with 1 (as two PCs on LAN), a two-seat Pile-On in Orb's state, the juggle on, the 8 view seeds at Medium, the pads from horde_check's T41. It reports for each player:
- insets a minute (aiming at about one), split stakes and awesome;
- awesome insets within 20 s of another: 0; stakes within 6 s: 0;
- the partner's stakes moments off your screen, while you weren't busy, with no inset: 0;
- insets with the strip over a fighter of your fight (you, your enemy, a pack body within your lunge's reach), from the frame's own rect and the drawn bodies: 0;
- insets of a moment already in your picture: 0;
- insets opened during your own beam struggle, cinematic, last stand or strip: 0;
- local split play (`net_seat` -1): 0 insets;
- Reduce flashing: a still, at most one change a second;
- the sim's hash with and without the inset: the same.

Not headless:
- the drawn second view (Rendering's);
- frame time (Performance);
- predicted-tick rollbacks online (Netcode's rig);
- the look: wipe-only stills from the web build, for the look gate.

## First values (to tune with QA's rate)

They're §8's table as written:
- awesome opens at 3 or more;
- the half-second pick;
- the 20 s and 6 s waits;
- the holds.

They're data in CamParams `PINSET_*`, beside `PANEL_*`.
