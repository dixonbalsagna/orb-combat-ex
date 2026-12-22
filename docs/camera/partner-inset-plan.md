# The partner inset: Camera's plan (2026-12-20)

> **SHELVED, 2026-12-21, by Orb's word** (docs/ep/vision.md). Nothing here is to be built or handed out, including "The strip you call up". The swinging ring replaces it (docs/camera/ring-snap.md).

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
| Show-off 2: a charged level-3 blow that lands, or any other slam | `horde_slam` (attacker); a landed blow with its charge level | slams yes; **needs** the charge level and the seat on a landed blow (`horde_blow` "hit" with `charge`, or a cue of the charge park's) |
| Show-off 1: a charged level-2 blow that lands, or a heavy that breaks a body | as above; `horde_break` with weight heavy and the breaker's seat | **needs** the same `attacker` on `horde_break` |

**Asks (Encounter, Simulation):** cues only, nothing hashed.
- `horde_break` carries `attacker` (the seat) and `source` (`blow`, `beam6`, `signature`).
- A landed blow names its seat and its charge level (0 to 3).
- A cue when a juggled body rebounds off a wall face, and when one is laddered through a building (names theirs).

## Audio and Netcode

- **The audio call and the caption (§8; UI's park docs/ui/pending/partner-inset/).** Each tick the rig lists `inset_cues`: [kind, partner_slot] pairs, and the host calls `AudioCues.partner_inset(S, kind, partner_slot)` for each, with kind `"stakes"` or `"awesome"` (Audio's names). UI shows the caption from the same list.
  - `"stakes"`: for every new stakes moment of the partner's, whether or not it gets an inset (refused, or dropped while you're busy), unless the moment is in your own picture.
  - `"awesome"`: only when an awesome inset opens.
  - Show-offs and the voice panel: none.
- **The strip's frame** for a partner inset adds `moment` (`"stakes"`, `"awesome"`, `"show-off"`), `partner_slot`, `end` (-1 or 1: the strip's end nearer the partner, the shortest way round) and `up_hold`.
- **Online and on LAN** (both run the rollback session; LAN's final tick is about 0 to 3 behind): the rig scores only from Netcode's confirmed records, `host.net_moments()` (docs/net/confirmed-moments.md).
  - One record per newly final tick, holding the cues of the kinds above, each seat's [stage, worn, hp, maxhp], the clash [A, D, mid], and the slams with their juggle sends.
  - `NetMoments.cues`/`types` take the show-off cues (`horde_blow`, `building_hit`) and each cue's `attacker`, `cause`, `stage` and `weight`: inset-cues' `grant-netcode.patch`.
  - Off the network the host hands in null, not an empty list, and the rig reads its own tick's events. In a network match an empty list means nothing new is agreed yet, so nothing is scored. Local split play never opens an inset anyway.
  - `net_moments()` drains its queue on each call, so only the inset scorer calls it, once a frame. Anything else that wants the moments (a debug feed) gets them from the scorer.

## The order of parks

1. **net-seat** (parked): one picture per PC, never a split.
2. **inset-core** (Camera), behind `partnerInset`:
   - the scoring table, its three kinds (stakes, awesome at 3 or more, show-off at 1 or 2), and the half-second pick (a blow that is both counts once, at its higher score);
   - the waits: stakes 6 s apart, ignoring every other wait; awesome 20 s after an awesome; show-off 10 s after a show-off or awesome; any two non-stakes insets 4 s apart;
   - holding back (in your picture; you're busy, with stakes waiting 1 s; no room);
   - the hold (show-off 1.5 s, contact through the send, the flight or the crater; awesome 2 s; stakes 1.5 to 5 s, a knock-out 1.4 s; ending early);
   - the strip's order: stakes, then awesome, then the voice panel (its place kept, not built: rulings §8's voice-line panel), then show-off. A stakes inset shuts a lower one; a show-off that comes while a higher strip is up drops;
   - the placement (the band away from your fight, at the end nearer your partner the shortest way round, never over you, your enemy or a pack body within your lunge's reach);
   - the shot (the strip's own camera on the moment's point, its slow push);
   - the setting read ("all / big moments / stakes only / off": big moments leaves out the show-offs; UI's, passed in as the strip's mode is). Show-offs have no cue or caption; stakes and awesome get UI's caption and Audio's cue.
   - Uses only the cues that exist; the rows that need new cues wait.
3. **inset-cues** (parked 2026-12-21, docs/camera/pending/inset-cues): the scoring rows for the new cues, the network's records read properly, and the host's wiring. Its README lists what's left before Orb's copy.
   - It also carries the strip you call up yourself (below), and two fixes to Game Design's §8: the strip is **live under Reduce flashing** (I had built a still), and a still, with Reduced motion or Panel cut-ins Still, holds at least 3 s.
4. **inset-up**: a tap of Up while it's open holds it until the swing ends. Waits on §9.7's swing (Simulation's step 1). Until then the tap holds it 3 s longer.
5. **The rings by distance online** (§8 reading §9.7): with the ring work.

Each park: the look gate, both flash modes, Camera's checks in both states.

## The strip you call up: who does what (for the EP to hand out, 2026-12-21)

Orb asked to see their partner by pressing Up. **It isn't in the next copy: no strip on a call, no hint.** In a network match a tap opens the strip on your partner for 3 seconds, live, with a wider shot: the whole partner and who's on them.

| # | What | Who | State |
| ---: | :--- | :--- | :--- |
| 1 | The call itself (`SplitRig.call_partner`), its wider shot, the two §8 fixes, and what came of the press (`inset_call`) | Camera | Written in `inset-cues`. **No Godot has run it** |
| 2 | The rest of `inset-cues`: records, wiring, the capture page's `seat=` | Netcode, Rendering, Tools | Parked, a read each |
| 3 | Up on a network: `partnerView` in `data/input/timing.json` on, and a tap in a LAN and an online match reaching the game once, from this PC's player only | Controls | To do. No new wiring: the tap already reaches `SplitView.partner_tap`, which now sends it to the strip |
| 4 | **The flash register's zoom.** It sizes every effect by the main picture. The strip is closer in, so an effect near the partner has to be sized by the strip's `cam_z` too while it's open, without making your own effects calmer | Rendering, with VFX's read | To do. **Before any flash reading** |
| 5 | Words for a press that can't open it: your partner is already in your picture, there's no room off the fighters, they're down, or Panel cut-ins is Off. Nothing during your own big moment. Then the hint and How to play's line | UI, then Legal for the words | To do |
| 6 | Does a call open with "Partner inset" set to Off? I built yes: that setting is about strips that open by themselves. Panel cut-ins Off still means no | Game Design | One answer |
| 7 | Camera's checks in both states, and the reading with `--call=600`, with and without `--still` | Camera | After the copy |
| 8 | The look gate, then the flash reading in both modes, with a partner's beam in the strip | Camera, with Tools | After 1 to 5 |
| 9 | Frame time with it open and live in a Pile-On ([the scene](../perf/partner-strip-scene.md)). If it's too dear, Rendering's second-pane cuts come first ([second-pane-cost.md](second-pane-cost.md)) | Performance | After 1 to 4 |

2 to 6 can go out together.

## What I can test headless

A reading, `render/camera/tests/partner_inset_read.gd`. Two rigs on one sim, one with `net_seat` 0 and one with 1 (as two PCs on LAN), a two-seat Pile-On in Orb's state, the juggle on, the 8 view seeds at Medium, the pads from horde_check's T41. It reports for each player:
- insets a minute by kind (stakes, awesome, show-off; aiming at 2 to 4 in all, most of them show-offs, about 5 s of inset a minute) and seconds of inset a minute;
- insets inside their waits (awesome within 20 s, show-off within 10 s of a show-off or awesome, any two non-stakes within 4 s, stakes within 6 s): 0;
- the partner's stakes moments off your screen, while you weren't busy, with no inset: 0;
- insets with the strip over a fighter of your fight (you, your enemy, a pack body within your lunge's reach), from the frame's own rect and the drawn bodies: 0;
- insets of a moment already in your picture: 0;
- insets opened during your own beam struggle, cinematic, last stand or strip: 0;
- local split play (`net_seat` -1): 0 insets;
- Reduce flashing: live, never a still. With `--still` (Panel cut-ins Still): always a still, held 3 s or more;
- the sim's hash with and without the inset: the same.

Not headless:
- the drawn second view (Rendering's);
- frame time (Performance);
- predicted-tick rollbacks online (Netcode's rig);
- the look: wipe-only stills from the web build, for the look gate.

## First values (to tune with QA's rate)

They're §8's table as written:
- awesome opens at 3 or more, show-off at 1 or 2;
- the half-second pick;
- the 20 s, 10 s, 6 s and 4 s waits;
- the holds.

They're data in CamParams `PINSET_*`, beside `PANEL_*`.
