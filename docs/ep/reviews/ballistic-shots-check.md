# Ballistic shots: the stand-in's check

2026-11-28, about 10:30 PST. For the EP. Read: the park `docs/architecture/pending/ballistic-shots/` (`ballistic.patch` 59d0e1af, with its check), the record `docs/sim/runs/8b80b7e1/ballistic-shots/s9/ballistic_check.txt`, Game Design's `docs/design/ballistic-shots.md` sections 1 to 9, and the combat directive's sections 2 and 3.

**Read, not run.** By hand, no panel. Both blockers come from reading the flight and input code beside the patch; one row flown with real held buttons would confirm each in minutes.

## Verdict

| Question | Answer |
| :--- | :--- |
| Land the code, switched off? | **Yes.** I found nothing that moves with the switch off |
| Is it built to Game Design's ruling? | **Yes**, rule for rule |
| Turn it on in Orb's build as "running is caught, sidestep to dodge"? | **Not yet:** two rules outside the patch undo both claims in real play (B1, B2) |

The park's own trial row turns it on in Orb's build as it lands. So either B1 and B2 are ruled first, or Orb's play page says both plainly.

## Blockers for Orb's build

**B1. A fighter who runs away still outruns every bolt.**
- Holding LT with the stick away from the rival is the Escape stance (`sim/core/act.gd:77-81`; both player slots, `sim/input/hub.gd:568`), and that stance flies 1.35 times faster (`sim/core/fighter.gd:626`). The factor carries into flat out (`sim/core/power.gd:247-250`).
- So the real runner flies **4,725 units a second at level 0** (the Rival 4,489). The bolt flies 4,380. Both grow by the same factor, so it holds at every level.
- Game Design's sums and the check's runner rows use 3,500. The check places the runner by script at that speed; it never holds LT. The rows pass, and the player they describe doesn't exist.
- This is the hole Orb named: "a lot of room in the current system for a player to simply flee combat constantly".
- **Needs Game Design's ruling.** The choices I see:
  - take the 1.35 off a fighter who is opening the gap, under the switch (the 73 then holds; I think Orb would want this one);
  - or raise seekers to 1.25 times the escaping speed (about 98 a tick, which passes the charged shot's 90, so that moves too);
  - or accept it and say so, which section 9 already argued against.
- **Then one row with real input:** LT held, stick away, from 900 back, at the three levels.

**B2. Any tap of LT in the last fifth of a second makes any shot pass, without moving.**
- The old rule is still on top wherever the director's blast rules run, as they do in the game: for 12 ticks after an LT press, a shot that touches him passes and is never offered to him again (`sim/director/blast.gd:403`; the press, `sim/core/act.gd:66`; the brawl's slip, `sim/director/brawl.gd:2606`).
- The check's "slips and brawl steps: 0 of 240 dodge a bolt" moved the target by script, so this rule never ran. In play a slip dodges a bolt every time it is pressed in those 12 ticks.
- The ruling says the opposite: "A slip or a brawl step never dodges a bolt by itself", and the dodge is a late change of course. Orb's words were "aimed and travel in a ballistic simulation like everything else", and they called the last-second LT escape "kind of cheesy".
- **Needs Game Design's ruling:** under the switch, does the dodge window still let shots pass? If it stays, the play page must say so, because Orb can't judge the sidestep while a tap does the job.

## The three things you asked about

**Speed by level: right for equal fighters.**
- The shot's factor is flight's own (`growth` to the power of `SimPower.level`, the line flight uses), and level does run 0 to 1. The rows at 0, 0.53 and 1 are the right three; "level 2" in the ruling is a slip on the page.
- **The 73 is tied to flight by hand.** Flight is also multiplied by the match's base (a setup can set 3,500 to 7,000), the fighter's own speed (Rival 0.95) and his stance. The shot gets none of these. I'd hold it with a check row, or write a seeker's speed as a share of its shooter's flat out.
- **Unequal levels are the normal case in play and no row covers them.** A tier-3 fighter's bolt flies 6,838 at a tier-1 fighter whose dash tops at 3,500, so by my sums his sidestep window is shorter than the one the rows show. I'd ask for two reported rows (no pass mark): weaker dodging stronger, and stronger running from weaker.
- **Row 3's windows were only read at level 0.** The ruling says they stay about the same at higher levels. One run at 0.53 and at 1 would show it.

**One pass: sound.**
- Once he is more than 90 degrees off its heading the shot becomes a straight shot with no target, and nothing but a deflect gives it one again. The test is on his place, not the lead point, which is right.
- Row 4 proves less than it reads: the target flies back after the bolt has gone. The code is what I'd rely on.
- **A seeker lives longer than the ruling assumed:** its arrival time plus 120 ticks, not 120. From 6,000 units a bolt can chase for about 3.4 seconds, and a runner at 3,500 is caught from about 2,200 back, not 1,600. It errs toward catching. Game Design should know.

**Ground and water: sound.**
- The path is cut where it first meets either, and fighters and buildings are only met before that point.
- **The match proof is empty.** The three computer matches flew 390 shot-ticks; no shot met ground or water and no charged shot met the ground, so both match rows passed on 0 of 0. The 200 scripted shots carry the row. The match rows should fail on zero.
- **The aim doesn't know about cover.** The lead is a straight line through any ridge, the feed still says "arrives in N ticks", and the computer will fire into hills. A chest is 40 units up, so a low rise or a crater's rim covers a standing fighter from a standing rival. QA's batch should count shots stopped by cover, by kind.

## The check models the dodge; it doesn't press it

- LT's dash is a formula in the test (1,000 to 3,500 over 12 ticks), moved straight up or down.
- Real flight up or down is 0.85 of top speed (`sim/core/fighter.gd:749`), and Orb dodges "usually up". So the real windows will be narrower than 5 to 14.
- **Ask:** one row that holds real LT and up through the input path from 2,400, reporting the window. That is the number Orb will feel.

## What Orb will see, for the play page

- Bolts are quicker (73 a tick, not 60).
- Running away with LT still beats them, until B1 is ruled.
- A tap of LT late makes a shot pass, until B2 is ruled.
- The computer never sidesteps (Encounter's, in the park's own list) and doesn't know about cover.
- Shots wobble in flight until VFX's change to the seeker's drawn path (the park's own note). I'd land that with the switch, or say it.
- The lob takes about 1.3 seconds.

## Small

- `Shot.life` steers the sim with the switch on and is not in the hash until the golden window. Fine for a trial; it must be added then.
- A deflected seeker gets 120 ticks, not arrival plus 120. Step 5 will redo it.
