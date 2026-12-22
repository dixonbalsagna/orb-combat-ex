# The right trigger and "charge": one rule for both modes (Controls, 2026-12-21)

The report to check: in a duel the right trigger charges a hit, while in Pile-On holding B or the right stick does.

## What the build does (measured)
Scratch copy of 8f7bffde2 in Orb's state, driven from pad events through the real input layer, a duel and Pile-On, rival near and far, each control held 90 ticks.

| Held | Duel | Pile-On |
| :--- | :--- | :--- |
| Right trigger alone | fills the Charge bar (+30). **No hit** | the same |
| B | a charged heavy | the same ladder |
| Right stick | a charged strike | the same ladder |
| Trigger first, then B | the charged heavy, as usual | the same |
| **B or stick first, then trigger, rival far** | **the charge is dropped** and the bar fills | **the same** |
| B or stick first, then trigger, in a brawl | the trigger is refused, the blow goes on | (spoiled by the pack first) |

**So the button does not have two meanings.** The trigger never charges a hit, in either mode. I did not find QA's record of the finding; if it saw a case outside this table, I need the run.

## Where a new player does trip
1. **The word.** "Charge" is the bar, the trigger's action ("Power: hold to charge") and what holding B does ("hold to charge"). Pile-On's card says charge means B or the stick; the duel's words send you to the trigger. A new player reads "hold to charge" and can't tell which.
2. **The dropped blow.** Squeeze the trigger while winding up at range and the blow is gone.

## The one rule (both modes)
> **Hold an attack to charge that attack. The trigger only fills your bar, and never takes a charge away.**

| Part | Today | Change | Cost |
| :--- | :--- | :--- | :--- |
| B and the stick charge the hit | built, both modes | none | none |
| The trigger only fills the bar | built, both modes | **words only:** the trigger's line reads "Power up" or "Fill Charge", never just "charge" | UI strings, pseudo-locale, Narrative's and Legal's read. No play change |
| The trigger never takes a charge away | not at range or in Pile-On | **a change to feel:** while B or the stick is charging, the trigger does nothing until you let go | You can't abandon a wind-up with the trigger (the dodge and the guard are untouched: not checked here). A player who squeezes early waits one release. Controls plus Encounter, small |

## The question for Orb
"If you are winding up a hit and squeeze the right trigger, should the hit stay (my pick), or should it drop so you can refill, as it does now?"

And, if the words are Orb's to choose: "Should the trigger's action be called 'Power up', so that 'charge' only ever means holding an attack?"
