# The flee rules: the stand-in's check

2026-11-28, about 16:00 PST. For the EP. Read: the park `docs/architecture/pending/flee/` (`flee.patch` 93b79937, with its check), the records in `docs/sim/runs/33730717/flee/`, Game Design's rules (`docs/design/grab-and-charges.md` section 3, `energy-stamina-body.md` section 13, `ballistic-shots.md` sections 9 and 10), and the combat directive's section 3.

**Read, not run.** By hand, no panel. I read the new `flee.gd` and every hook line by line, the check's rows, and the flight, input and director code beside them.

## Verdict

| Question | Answer |
| :--- | :--- |
| Land the code, switched off? | **Yes.** I found nothing that moves with the switch off, and all eight new fields are hashed while it's on |
| Is it built to Game Design's F1 to F4? | **Yes**, rule for rule, with the ruled data block |
| A blocker in the code? | **None found** |
| On in Orb's build as "fleeing is fixed"? | **Not yet.** The proof shows the costs are charged, not that running stops paying (B1), and the player is told nothing (B2) |

## Before it goes on in Orb's build

**B1. Nobody has measured whether running still pays.**
- **The runner row:** QA's pad with LT held, 4 matches of 60 seconds against Easy, both switches on. He opened the gap on 11,400 of 14,150 ticks, his wind reached 0, and he was "knocked out in 0". The record has no health lost and no on-against-off.
- **What the rules take, a pure runner doesn't use.** He throws nothing, so he needs no energy. He guards nothing. What's left is 20% slower after 17 seconds.
- **By flight alone the chaser never gains.** Chasing flat out inside 4,500 spends wind at the runner's rate (as ruled), so both are winded together. What catches him is a press and a bolt, both outside this patch.
- **What a press does when it reaches him isn't touched.** On the pad, LT with the stick away is the Escape stance (`SimAct.stance`), so every runner these rules price is holding it. The director then plays its own gamble: caught, or "SLIPPED AWAY" (`sim/director/melee.gd`, `opSlip`). That reads neither the turned back nor the wind. I didn't trace its odds.
  - The directive kept the Escape stance as "the honest way to disengage" against "flying away without it". On the pad they are the same hold.
- **The check plays no blow at a runner.** F4's one shot row scripts him at 1,000 a second with the shooter 300 behind.
- **Orb's words:** "a lot of room in the current system for a player to simply flee combat constantly". The number that answers it is what running costs him in health.
- **Ask QA or Simulation** (one batch): the LT runner over full-length matches, ballistic on, flee on against off, same seeds, Easy and Medium:
  - health lost a minute, and how long until he's knocked out;
  - bolts that landed in a turned back;
  - presses that reached him: caught against slipped.
- **Ask Game Design:** may a fighter whose back is turned, or who is winded, still slip a pursuit?

**B2. The player is told nothing, and F4 refuses a press.**
- `flee.gd` sends no cue and no feed line.
  - Winded, he is 20% slower with no sign.
  - Turned back, LB does nothing for the rest of the run and 12 ticks after.
- F4 is ruled, so it stands. But the stamina page's own promise was "no press is ever refused", and a guard that fails silently reads as a broken button. I think Orb would report it as a bug.
- **Ask Simulation:** a cue and a feed line at each change (winded on and off; back turned on and off). The feed then explains it, and Audio, Controls and Animation have something to answer. No meter: "nothing new on screen" stands.
- **Until then, Orb's play page must say both.**

## For Game Design to rule

**M1. One tick with the stick centred gives the guard back.**
- The count of opening ticks goes to 0 on any tick he isn't opening (`SimFlee.tick`). A runner who lets the stick go for a tick or two every second never turns his back. By my sums it costs him about one tick of travel.
- It happens by itself too: QA's straight-line runner had his back turned on 6,109 of 11,400 opening ticks. Each new run starts with a second and a half of guard.
- It's built as ruled ("for 90 ticks or more"). **I'd make the count drain instead of clear** (say 3 a tick while he isn't opening), as a data key.

**M2. What a fighter who doesn't flee pays is unmeasured.**
- F1 as ruled charges LT flight in any direction inside 4,500: chasing, and the LT dodge that ballistic shots made the real dodge.
- The wind rests at 0 inside the running exchange, and the plain blows' refill isn't built yet.
- The computer holds the dash whenever it closes from beyond 700 (`sim/director/ai.gd`, `i.dash = dist > 700.0`).
- **The "stands and fights" row can't show this:** its two pads never press LT. The check's header promises a fighting pad against the computer; the record has no such line.
- **Ask**, from the same batch as B1: for the kit player and the computer, the lowest wind and the share of ticks winded.
- **Ask**, one row: the real sidestep (`ballistic-shots.md` section 10, row 3) flown winded. At 0.8 speed its window narrows.
- If ordinary fighters are winded often, that's a 20% slowdown nobody sees. The lever is row 4's own: `restInExchange` 0.25.

## The four rules as built

- **F1, the wind: sound.**
  - The spend reads the buttons, not the flight. LT and the stick spend wind while a held beam plants him (`flightSpeed` drops his dash there; `SimFlee.tick` doesn't ask). Small.
  - LT with the stick at half flies at half of flat out and spends nothing (1,750 a second at level 0). That's slower than winded, so no hole.
- **F2, resting: sound.** A fighter past 4,500 who stops opening the gap rests and gets energy back. That's the comeback valve, as ruled.
- **F3, no free energy: sound.** The computer picks the Escape stance when it's low on energy (`ai.json` `stance.escape.lowKi`), and that now earns it nothing while it runs. Encounter should know.
- **F4, the turned back: sound, at the right gate.** The guard and its press both leave the intent before the stance is read.
  - The match audit's "guard while turned back: 0" is 0 of 0: QA's runner never presses LB. The scripted rows carry it.

## With the other switches

- **Only on top of ballistic shots.** With ballistic off, a winded runner (3,780) still outflies a fresh chaser (3,500). The README says so. The trial list should tie `flee_rules` to `ballistic_shots`, or the play page should.
- **The beam trial:** a winded fighter's LT dash out of a beam is 20% slower, and a turned back can't press the powerful block. Both fit the rules. No row flies them together.

## Small

- `vitals.json` is read on every match, on or off. Worth one look that it's in the packed build.
- Netcode's grant is optional. I'd take it.
- The wind is 100 at every tier, and only flight spends it, until A-ENERGY-01.

## Order I'd take
1. Land it, off.
2. Simulation: B2's cues and feed lines, and M1's lever if Game Design takes it.
3. QA: one batch for B1 and M2.
4. Game Design: the slip against a turned back, and M1.
5. On in Orb's build after step 2, with ballistic shots on, and B1's open question on the play page if the batch isn't in.
