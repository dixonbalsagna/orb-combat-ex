# Who a press goes at: facts for the target-choice spec (Encounter, 2026-12-08)

Read-only, from main f27e3e6eb. No probe was run: the two "across" cases already have rows in `sim/director/tools/outside_check.gd`, which isn't in CI.

**What ships.**
- The menu: Solo (1v1 against the computer) and Versus (1v1, two players on one PC) are ready. Couch 2v2 and Horde (Pile-On) say Coming (`ui/data/modes.json`).
- 2v2 runs only in the LAN build: `--lan-2v2` (two separate fights) and `--lan-2v2-together` (hits across fights and blows from outside on), with p1 and p3 human, and p2 and p4 the computer (`net/lan.gd:32-34`).
- Pile-On for two over the network is parked, off on main.

## Per mode

**Versus 1v1 (and Solo).**
- Every press goes at the one rival: light, heavy, signature or beam, grab, blast. That rival is `DirBrawl.rivalOf` (`brawl.gd:220`), which reads `SimRoster.opp` (`sim/core/roster.gd:64`). It never changes.
- The stick at the press shapes the move (the approach, the beam's angle, the launch pick), never who it goes at.
- The computer has the same one rival.

**Versus 2v2, separate fights** (`--lan-2v2`; `data/fight/cross.json` enabled false).
- Two 1v1s on one planet (`sim/core/stage.gd`). Teams are slots 0 and 2 against 1 and 3. Your rival is the other body in your fight, fixed from the start, and nothing reaches the other fight.
- Pairs change only through `SimStage.trade` (`stage.gd:244`). It exists, but it's refused while either fight is busy, and no shipped code calls it.
- The stick and the computer work as in 1v1.

**Versus 2v2 together** (`--lan-2v2-together`: cross and `outside` on). As above, plus:
- **Light or heavy, with no exchange of yours running:** if an enemy from the other fight is within 3 bh (`interrupts.json outside.reachBh`) and nearer than your own rival, the press becomes a blow from outside at him (`DirOutside.takes`, `outside.gd:67`, and `focusAcross`, `:198`). Once your own fight is finished, a press flies to the nearest enemy anywhere (`:73`).
- **Blast (RB with X or Y):** the same rule out to 40 bh (`shotReachBh`; `shotAcross`, `outside.gd:210`; `blast.gd:179`). The bolt is made in the other fight.
- **Beams:** still fired at your rival, but they hit any enemy of the other fight in their width (`SimCross.beams`). Nothing ever reaches a partner (`cross.gd`, its header).
- **When both fights end** with one fighter standing on each team, those two become one fight ("TWO LEFT", `SimStage.rejoin`, `stage.gd:285`).
- **The stick** never enters the focus: distance alone decides it.
- **The computer:** as a player. It also flies to the other fight once its own is finished, and drops its fight to go at whoever has its partner on the brink (`aiRescue`, `outside.gd:159`).

**Pile-On** (the horde; its switch is off on main). Seats are the players, places are the pack bodies, all in one fight.
- **X, Y or B:** the nearest pack body inside the lunge's reach (1,333 units, about 17.8 bh) at the press (`DirHorde._pick`, `horde.gd:549`). That pick becomes his mark (`:486`). With nobody in reach, he swings at the air.
- **The stick at the press:** held past half, a body behind the stick is taken only if nobody is on the stick's side (`:560`). With no stick, the nearest body wins, in front or behind.
- **Signature or beam:** refused ("horde_sig", `horde.gd:468`). **Grab:** refused ("horde_grab", `grapple.gd:169`).
- **Blast:** fired at his mark (`blast.gd:165`, through `SimRoster.opp` to `S.horde.mark`), not picked again at the press.
- **His mark changes** at each blow's pick, and when the marked body falls (to the nearest pack body, `horde.gd:600`, `_marks`).
- **A seat never targets a seat:** `_pick` reads places only. With two players, each seat's picks are its own.
- **Pack bodies:** a body's mark when it arrives is the seat with fewer pack bodies on them (`_markFor`, `:241`). It moves when that seat goes down or leaves, or when the body passes the leash (then the nearer seat that is up), never during its own wind-up.
- **Computer seats:** a seat with nobody on it starts parked, away (`sim/core/horde.gd:109`). Game Design's ruling on computer seats is still open.

## Where a player can fly at someone he didn't mean
1. **2v2 together, light or heavy:** an enemy from the other fight 2.9 bh away while your own rival is at 3 takes the press (`outside.gd:198-207`). `outside_check:167-177` is the converse row: own rival nearer, no blow from outside.
2. **2v2 together, blast:** anyone from the other fight within 40 bh and nearer than your rival takes the bolt (`outside.gd:210`). `outside_check:283-311` shows it with an enemy 1,500 units away. 40 bh is most of a screen.
3. **2v2 together, own fight over:** every press flies to the nearest enemy, however far (`outside.gd:73`).
4. **Pile-On, no stick or a stick under half:** the nearest body within 17.8 bh takes it, even one behind you (`horde.gd:557-564`).
5. **Pile-On, blast:** it goes at the last body you struck, not the one in front of you (`blast.gd:165`).
6. **Pile-On, your mark fell:** you're quietly re-marked to the nearest pack body (`horde.gd:600`), and your next blast goes there.

1v1 and 2v2 in separate fights have no such case: there's only one rival.

## What "switch focus" and "go to my partner" would touch
- **Free buttons:** RT with X, Y or A reaches the intent as `special`, and nothing reads it yet (`interrupt.gd:439`, `EMPTY_CELLS :465`). Which one to use is Controls' call.
- **Switch focus in Pile-On:** a focus the seat holds, which `_pick` prefers and `_marks` keeps while that body stands.
  - It's `horde.gd` only (`takes`, `_pick`, `_marks`); the blast already follows the mark.
  - The state: `S.horde.mark` is hashed (`hash.gd:239`). A lock flag would go in `f.act.dirI` (hashed, `hash.gd:222`) or in `HordeRun` (sim/core, which needs Simulation's grant).
  - The horde isn't in the golden's matches, so the golden doesn't move.
  - About 40 to 80 lines, plus `horde_check` rows.
- **Switch focus in 2v2 together:** an explicit focus (a new slot in `DirOutside`'s `dirI` block), set by the press, replaces `focusAcross`'s distance rule; `takes` and `shotAcross` read it.
  - Hash: `dirI`. The golden doesn't move (outside is off there).
  - About 50 to 100 lines, plus `outside_check` rows.
  - UI's coop marks (`docs/ui/pending/coop-marks/`) would show it.
- **Switch focus in 2v2 separate fights:** the only route is `SimStage.trade`, which swaps the two partners between fights.
  - Its comment says "a real tag needs Encounter's side" (`stage.gd:241`).
  - The LAN build already follows bodies through a trade (`net/session.gd:419`).
  - It's refused while either fight is busy: an exchange, a beam, a shot, a launch, a KO.
  - About 60 to 120 lines and rows. `trade` itself is Simulation's.
- **Go to my partner:** a rush at the partner, the way `DirOutside._toward` (`outside.gd:220`) rushes at an enemy.
  - **Pile-On:** both seats are in one fight, so it's about 40 to 80 lines. The pack's marks follow by the leash.
  - **2v2:** the partner is in the other fight, so it's a trade or the cross rules. A body can't leave its fight's pair today.
  - **Either mode:** it would be refused mid-exchange, as `trade` is, or end a brawl the way a brawl exit does. The rival's pursuit then decides what he does.
- **The two-fighter ratchet** (`tools/ratchet-two-fighter.mjs`): new code reads `DirBrawl.rivalOf` and `exOf`, never `fighters[0]`, `fighters[1]`, `S.dirS.ex` or `SimRoster.opp`.
