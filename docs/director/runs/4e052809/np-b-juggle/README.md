# NP slice B: the break, the juggle and the slam (Pile-On)

Encounter, 20 December, the lead build for milestone NP items 3 to 7: Game Design's `docs/design/rulings-2026-12-20.md` §2, and §3's sends, with Combat's numbers. It's on Simulation's juggle core (`sim/core/juggle.gd`, f87c38216, with its landing fixes f8ce8b580), which flies, lands, bounces, rebounds and slams a broken body. The rules are here. The one switch is Simulation's `S.jugOn` (`horde.json` `juggle.enabled`, or a setup's `"juggle"`), off on main and in Orb's state today. With it off, nothing changes. Slice C (§4 and §5) follows.

## What it does (`sim/director/horde.gd`)

- **The break.** The blow that spends a body's toughness breaks it open instead of felling it. A face press, a stick strike and a shot all can.
  - A light on a standing body pops it `popBh` (0.5 bh) at `popRiseDeg` (70°), up and a little back.
  - A light or a medium in the air sends it by Combat's send table. The distance rules: a light 1 bh at 60°, a medium 2 bh at 42° (a heavy's row, 3 bh at 30°, is for catches). The speed is derived: what flies that distance at that rise under the hang's gravity (228 and 301 a second), so a plain send fills the core's 40-tick hang at real pace. A stick up strike keeps that speed and turns it to `stickUpRiseDeg` (75°), a down strike to `stickDownRiseDeg` (−45°).
  - A heavy is the planner's launch, as a heavy fall's (the wall slam and the ladder, and the tips), and its juggle starts at its first catch.
  - The first landing bounces `bounceBh` (1.5 bh).
  - It's cue `horde_break` (text the weight, source the kind), with the breaking seat on the event's `attacker` (UI's hint).
  - From then on it's broken (`DirHorde.broken(f)`, pack phase 8). It throws nothing and guards nothing, and the pack no longer counts it. Its place refills: a flight slot takes it, as a sent body. On main's data fall flight is off, so there are no flight slots and it keeps its place until it's down.
- **The juggle.** For `windowTicks` (45) after each send, a blow can reach it.
  - Lunges and the target's order reach broken bodies in the flight slots too (`_bodyEnd`), and both seats can hit it: the pinball.
  - A catch sends it on by the blow's weight: its distance × `rehitMul` (0.85) for each catch before it. The first catch flies the whole distance, the next 0.85 of it, then 0.85², and so on (Combat).
  - No rising blow after a rising blow (GD's s05): an up strike that follows an up strike goes along the attacker-to-body line instead. A rising blow is an up strike, or a heavy break whose planner launch is the UPPERCUT. A plain send's arc isn't one, though every send rises, and nor is a ground hop. Combat's air pools hold no rising pieces.
  - Each catch is cue `horde_juggle`: text the count from 1, source "weight/dir" ("light/along", "medium/up"), and `attacker`.
  - A shot that lands on it carries it on as a blow of its weight.
- **The cap.** After `capBlows` (6) catches, or `capTicks` (150) since it began, it falls, and the next blow that catches it slams it, whatever it is.
- **The slam.** B, or the stick's down strike, on a body in the air slams it, as does any catch past the cap. It's `SimJuggle.slam`: down at 2,000, the bury, and a crater by tier.
  - The press says so: `horde_blow` "start" with source "slam", and `DirHorde.willSlam(S, A)` reads it, so Animation's piece is never a guess.
  - At its landing comes `horde_slam` (source "B" or "down", and `attacker`), then down.
- **The ground window.** A landing that wasn't a slam opens the body's one window. It's cue `horde_bounce` "land": the body lies open to blows on its torso and limbs.
  - Up to `ground.blows` (3) blows, each a `ground.bounceBh` (0.5 bh) hop into a fresh juggle (the cap starts again: Combat's freshResetsCap).
  - **Encounter's reading, for Game Design:** a 0.5 bh hop hangs at least the core's 40 ticks, longer than `ground.windowTicks` (30). So the window's 30 ticks run while it lies, and each landing between its hops opens them again while blows are left.
  - With none left, or after 30 ticks with no blow, it's down.
- **Down.** Final. Only now is it counted felled (`R.up`, so a wave clears when its last body is down, never while one is still juggled). The knock-out's energy is paid (`energyOnFall`; slice C adds the slam's bonus). It goes away with `horde_fall` "down", and the pane's fallen picture lies where it landed.
- **Combat's hard rule: the piece picker** (`DirHorde.jugPiece`), from Combat's four pools by the seat's own fighter (`data/combat/recipes.json`: `brawl.juggle.air`, `brawl.juggle.ground`, `brawl.slam`, `brawl.slam.down`).
  - It never throws one of the last two pieces that seat threw at that body. The history is per seat per body, because Combat's screen checks each string of blows one body takes.
  - A per-seat history would run dry: the slam pools hold two pieces, and a break-then-slam loop would leave the third slam with nothing.
  - The juggle pools hold three or more, and the slam pools share nothing with them, so a pick is never empty.
  - Air and ground picks are a keyed draw; a slam takes Animation's pick first (the first piece, or the second when charged).
- **The bruiser's guard** (slice A) doesn't apply to a broken body. `guardUp` is false once it's broken.

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-b-juggle.patch` | `sim/director/horde.gd`; `sim/director/tools/horde_check.gd` (T39, T40, T41) | Encounter's |
| `grant-horde-data.patch` | `data/fight/horde.json`: Encounter's keys in the shared `juggle` block, beside Simulation's (`send`, `stickUpRiseDeg`, `stickDownRiseDeg`, `coneDeg`, `popBh`, `popRiseDeg`, `plannerShare`, `windowTicks`, `rehitMul`, `capBlows`, `capTicks`, `bounceBh`, `ground`, and `slam.bh` and `slam.coneDeg`) | Encounter's file in practice; the numbers are Combat's |
| `grant-tools-horde-schema.patch` | `tools/schemas/fight-horde.schema.json`: those keys in the `juggle` block, and `jugSend` | **Tools' (a grant)** |

Cut on 4e0528091 (main, with Simulation's juggle core and its landing fixes, GD's updated rulings, T36 and slice A in).

## For the EP to route

- **Game Design:** the ground window's reading above (30 ticks per lie, three blows in all).
- **Game Design:** a heavy break whose planner launch is the UPPERCUT counts as a rising blow ("a rising piece such as an uppercut"), so a first catch by an up strike after it goes along the line.
- **The strong block on a fodder** (a perfect block of its blow) stays a plain fall, not a break: it spends no toughness.
- **The walls:** `DirWalls.tick` skips a juggled body, in whichever of walls-director and this lands second. Simulation adds the same skip to `contactLine`.

## The rows (horde_check)

The juggle is on in each row: a setup's `"juggle": true`.
- **T39, the piece picker.**
  - The pools are shaped so a pick can't be empty. Protagonist: air 5, ground 3, slams 3 and 2. Rival: air 6, ground 3, slams 3 and 2. Reference: 3, 3, 2 and 2. Each slam pool is apart from the juggle pools.
  - 654 picks over 120 bodies, two seats taking turns unevenly: none empty, none one of that seat's last two on that body.
  - The slam takes Animation's pick first: 120 of 120.
- **T40, the juggle on staged bodies.**
  - A light breaks a body in the air. It's `horde_break` "light" with the seat on `attacker`, sent at 60.0° and 228.0 a second (1 bh), juggled and not yet counted felled.
  - Two catches by plain lights, "1 light/along" and "2 light/along", at 228.0 and 210.2 a second (the first whole, the second 0.85 of the distance). Both rise at 60.0°: a plain send isn't a rising blow.
  - Rising blows, on a body high in the air: an up strike rises 75.0° ("1 light/up"); a second up strike goes along the attacker-to-body line; a plain light then rises at 60.0° again.
  - A light's send comes back to its height 1.000 bh away after 39.5 ticks: Combat's 1 bh ±0.05 in the core's 40. It's measured high in the air, where it would land on flat ground, so the ground's shape can't move it.
  - B on it: the press says slam, `horde_slam` "B" comes at the landing, then down, counted felled.
  - The cap: 6 catches, then the next Y slams.
  - On the ground a light pops it (70.0°), its landing opens the window, 3 hops, then down.
  - The ground case prints the body's trail if it fails (it found Simulation's near-cliff case, fixed in f8ce8b580).
- **T41, a two-seat Pile-On with the juggle on** (X, Y, B and the stick down in turn), 60 s:
  - seed 5: 66 breaks, 95 catches, 64 slams, 65 downs;
  - seed 9: 74, 78, 74, 74.

  In both, no broken body struck, outlived its wave, passed the cap, or stayed up over 12 s.

## Gates

On 4e0528091 with all three patches:
- `git apply`: clean, and in order with slice C part 1's four after them. 0 CR bytes. No leaked paths.
- **The juggle off changes nothing.** 12 AI matches: a duel on the default world (with no key and with `"walls": false`), gen 2 and field planet 7; Pile-On on the default world and on field planet 7; seeds 4 and 12345; 3,600 ticks each. Every gameplay hash at 1,200, 2,400 and 3,600 ticks matches clean main, line for line, on main's data and in Orb's state, with no script errors.
- horde_check `--only=t36` to `t41`, main's data: 30 checks, 0 failed.
- The full horde_check, main's data: 429 checks, 0 failed.
- horde_check `--only=t36` to `t41` in Orb's state (`--trial`): 31 checks, 0 failed. The full horde_check in Orb's state: 431 checks, 0 failed, T40's ground case included.
- The data job: 43 steps, 0 failed.
