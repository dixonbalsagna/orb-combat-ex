# The everyday pass, and what makes a rally climb

Combat, 21 December 2026, for Game Design's `docs/design/co-op-setups.md` §2 to §4 (cc84adb70). *Measured* means a run of main (8f7bffde2) in Orb's state, on flat ground. *Arithmetic* means worked out on paper. 60 ticks is a second; 1 bh is a body height.

## 1. Can a plain up strike buy a partner a second in the air?

**Yes, with the medium (Y and the stick up), once §4's window lasts the whole flight.** Today the window shuts first.

*Measured*, on an enemy standing on the ground:

| The strike that breaks it | In the air | Top | Travels | Can be hit for |
| :--- | ---: | ---: | ---: | ---: |
| X, stick up | 39 ticks (0.65 s) | 0.3 bh | 0.5 bh | 39 |
| **Y, stick up** | **58 ticks (0.97 s)** | 0.9 bh | 1.0 bh | 45 |
| B (the planner's launch) | 82 ticks (1.37 s) until it lies still | 3.1 bh | | 46 |

- **X is not a pass.** On a standing enemy it's the small pop. It only reaches a second when the enemy is already 1 bh up (59 ticks).
- **Later up strikes get shorter:** a Y catch hangs it 64, 59, 56, then 52 ticks.

**How late the partner can press X** after a Y up strike, standing on the side the body flies toward (presses counted from the strike):

| Partner's distance | The press lands after | Latest press today (*measured*, steps of 5) | Latest press with the whole flight (*arithmetic*) |
| :--- | ---: | ---: | ---: |
| 5 bh | 14 ticks | 30 | 44 |
| 10 bh | 19 | 25 | 39 |
| 15 bh | 25 | 20 | 33 |
| 20 bh | out of reach | never | needs the rush |

A person needs about 20 ticks to see something and press. So today it's comfortable at 5 bh and just possible at 15. With the whole flight it's comfortable out to 15 bh. **Beyond that the pass has to be B,** as §3 says.

## 2. What makes two or three returns visibly climb?

**The numbers in §2 work: 3.2 times the send (more at higher tiers, as §2 has it), 0.6 kept, and the cap.** Heavies from a 707 pass go 1,688, 2,277, 2,500: steps of 2.4, 1.35 and 1.10. I'd call a step of 1.15 or more visible (*first value*; nobody has tested it). By that line there are two clear steps at every tier. The third shows at none.

**The condition attached to them doesn't work.** The 3.2 counts only at the end of a rush, and a rush only starts beyond lunge reach (about 18 bh). But a rush carries the returner right up to the sender. *Arithmetic*, tier 1, heavies, a press 12 to 20 ticks after each send:

| Players start | After the first return they stand | The second return is |
| ---: | ---: | :--- |
| 24 bh apart | 6 to 7 bh apart | a plain hit at best: 1,688 drops to 1,408 |
| 40 bh | 8 to 9 bh | the same |
| 60 bh | 12 to 13 bh | the same |

So one return climbs, then the rally slows down: 1,688, 1,408, 1,240, 1,139. It climbs again only if the last hitter flies away flat out each time, and by the third return the two are 50 to 70 bh apart. The picture is about 20 bh across.

**Recommended: count the change of hands, not the rush.** The 3.2 applies when you hit a body **your partner sent,** from any distance. Your own body, hit again, is a plain hit. Nothing else in §2 moves.

- **It still protects solo play.** The multiplier was tied to the rush so a lone lunge couldn't send a light 29 bh. Alone, nothing changes hands.
- **You can stand and return it.** The body comes to you, so the rally happens in one picture and nobody has to fly flat out. That also fits Orb's word on speed.
- **It gives time to press.** *Arithmetic*, heavies at tier 1, each return met 3 bh out:

| Apart | 1st return arrives in | 2nd | 3rd |
| ---: | ---: | ---: | ---: |
| 16 bh | 35 ticks | 20 | 13 |
| 24 bh | 56 | 36 | 27 |
| 32 bh | 77 | 51 | 41 |

- **Closeness ends it by itself.** Under about 16 bh the third return beats a person's hands, which is a fair way for a rally to end. Mediums give about a fifth more time.
- **Higher tiers need more room.** At tier 3 heavies arrive in 34, 23 and 17 ticks from 24 bh. If QA finds that too fast, cap a rally at 2,500 at every tier before touching the 3.2. The price is that tier 3 then climbs once, not twice, and tier 4 barely at all.

## Not tested

- The rally is paper only: one line, no fall, no walls, and nobody pressing late or missing.
- Every number here is from today's speeds. If the speed pass (§18) changes flight or the lunge, both tables are worked out again.
