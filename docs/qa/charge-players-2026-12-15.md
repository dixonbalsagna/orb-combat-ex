# The charge players, read 14 to 15 December 2026

QA's two scripted players who only charge (B and the right stick), 60 matches in each of 12 arms, 720 matches, from [charge-players.md](charge-players.md). What each arm is and how the tables are made is there.

**What was run.** The B arms ran on a throwaway tree of `dd95bc81b` with the parked full-mark and first stick-charge patches. The stick arms ran on a throwaway tree of `40c31e218` (stick-charge landed), with QA's own player; both in Orb's full state, one-on-one (`horde` false), headless, below normal priority, at most two Godot processes. Easy: the cost line of 80% was withdrawn as a gate by Game Design on 13 December (rulings section 8), so Easy is reported only.

**Two readings to carry with the tables.**
- "Refused: late" in the stick arms is the sim's word for a charge it did not name. In a traced sample of 6 matches, 9 of the 10 charges so labelled while still held were taken by a rival's blow that launched the player ("something took him"); none was in a brawl. So GB-030 (a planted stick charge lost when a brawl starts) did not show. The new charge-causes (35e32c600) names these.
- "Holds answered at once by a planned exchange" (stick only: 2.5 to 10.5% of holds) are not charges and are left out of begun and stopped. They are the 31-in-156 of rulings section 7, as a baseline. On B the same happens (about 5 to 10% of holds in one-match checks), but B arms did not count it; they never counted as charges.

## The cost: the player who only charges wins at most 55% at Medium (Easy is reported, and should stay above Medium)

| Level | Player | B: won | Stick: won | Line |
| :--- | :--- | ---: | ---: | ---: |
| easy | plain | 98.3% of 60 | 31.7% of 60 | reported |
| easy | room | 93.3% of 60 | 36.7% of 60 | reported |
| easy | close | 88.3% of 60 | 48.3% of 60 | reported |
| medium | plain | 83.3% of 60 **over** | 26.7% of 60 | 55% |
| medium | room | 45.0% of 60 | 21.7% of 60 | 55% |
| medium | close | 26.7% of 60 | 33.3% of 60 | 55% |

Draws and matches that hit the time cap count as not won.

## Spacing: with room 90 in 100 reach full; at arm's length a charge is stopped at least twice as often

| Level | Hand | Room: reach full | Room: stopped | Arm's length: stopped | Holds |
| :--- | :--- | ---: | ---: | ---: | :--- |
| easy | b | 94.7% of 4078 | 4.4% | 11.5% of 4727 | room yes, twice yes |
| easy | stick | 96.6% of 5860 | 3.8% | 7.1% of 6789 | room yes, twice **no** |
| medium | b | 92.8% of 5182 | 6.2% | 27.1% of 5056 | room yes, twice yes |
| medium | stick | 95.8% of 7260 | 3.6% | 6.6% of 7271 | room yes, twice **no** |

## Every arm

| Arm | Matches (won, lost, draw, time cap) | Holds tried | Charges begun | Reached full | Stopped before the let-go | ... after full | Mean gap at start, bh |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| easy plain b | 60 (59, 1, 0, 0) | 6311 | 3202 | 76.1% | 12.0% | 7 | 3.0 |
| easy plain stick | 60 (19, 41, 0, 0) | 12581 | 6680 | 78.1% | 8.1% | 117 | 3.3 |
| easy room b | 60 (56, 4, 0, 0) | 6460 | 4078 | 94.7% | 4.4% | 14 | 7.0 |
| easy room stick | 60 (22, 38, 0, 0) | 7542 | 5861 | 96.6% | 3.8% | 134 | 7.3 |
| easy close b | 60 (53, 7, 0, 0) | 6722 | 4727 | 55.7% | 11.5% | 2 | 0.5 |
| easy close stick | 60 (29, 31, 0, 0) | 7756 | 6789 | 72.9% | 7.1% | 68 | 0.6 |
| medium plain b | 60 (50, 10, 0, 0) | 8150 | 4652 | 69.2% | 23.9% | 9 | 1.9 |
| medium plain stick | 60 (16, 44, 0, 0) | 13907 | 7449 | 87.3% | 7.1% | 269 | 3.0 |
| medium room b | 60 (27, 33, 0, 0) | 7786 | 5182 | 92.8% | 6.2% | 22 | 6.5 |
| medium room stick | 60 (13, 47, 0, 0) | 8849 | 7329 | 94.9% | 3.6% | 75 | 6.1 |
| medium close b | 60 (16, 44, 0, 0) | 6485 | 5056 | 62.1% | 27.1% | 2 | 0.3 |
| medium close stick | 60 (20, 40, 0, 0) | 8242 | 7271 | 84.0% | 6.6% | 197 | 0.6 |

## Met a flight strike (a stick charge spent stopping one: landed, not stopped)

A charge that met one before full is left out of the "reach full" share above.

| Stick arm | Met, in all | A match | At the top stage | Share of the player's damage |
| :--- | ---: | ---: | ---: | ---: |
| easy plain stick | 3 | 0.05 | 0 (0.0%) | 0.1% |
| easy room stick | 1 | 0.02 | 0 (0.0%) | 0.0% |
| easy close stick | 3 | 0.05 | 1 (33.3%) | 0.0% |
| medium plain stick | 38 | 0.63 | 9 (23.7%) | 0.6% |
| medium room stick | 69 | 1.15 | 0 (0.0%) | 2.1% |
| medium close stick | 63 | 1.05 | 15 (23.8%) | 1.0% |
| every stick arm | 177 | 0.49 | 25 (14.1%) | 0.6% |

## His signature dropping a blow already let go (rulings section 4: back to Game Design over 1 in 50)

54 of 61674 released charges (0.1%): 54 on their way in, 0 in a brawl.

No "let go" or "on the way" cause was seen.

## Holds answered at once by a planned exchange (no charge: not counted as begun or stopped above)

- easy plain b: not counted on its own in this run.
- easy plain stick: 1325 of 12581 holds tried (10.5%).
- easy room b: not counted on its own in this run.
- easy room stick: 348 of 7542 holds tried (4.6%).
- easy close b: not counted on its own in this run.
- easy close stick: 760 of 7756 holds tried (9.8%).
- medium plain b: not counted on its own in this run.
- medium plain stick: 1191 of 13907 holds tried (8.6%).
- medium room b: not counted on its own in this run.
- medium room stick: 221 of 8849 holds tried (2.5%).
- medium close b: not counted on its own in this run.
- medium close stick: 604 of 8242 holds tried (7.3%).

## Lost with no cue from the sim (seen only in its state; charge-causes is to name them)

- easy plain b: not counted on its own in this run.
- easy plain stick: 8 of 6680 charges begun (0.1%). The sim's debug line: no word from the sim either 8.
- easy room b: not counted on its own in this run.
- easy room stick: 3 of 5861 charges begun (0.1%). The sim's debug line: no word from the sim either 3.
- easy close b: not counted on its own in this run.
- easy close stick: 0 of 6789 charges begun (0.0%). The sim's debug line: none.
- medium plain b: not counted on its own in this run.
- medium plain stick: 10 of 7449 charges begun (0.1%). The sim's debug line: no word from the sim either 10.
- medium room b: not counted on its own in this run.
- medium room stick: 24 of 7329 charges begun (0.3%). The sim's debug line: no word from the sim either 24.
- medium close b: not counted on its own in this run.
- medium close stick: 0 of 7271 charges begun (0.0%). The sim's debug line: none.

## Back to Game Design (rulings sections 3 and 4)

No trigger is met.

## What stopped them, and what the ones let go did

- **easy plain b.** Stopped by: a beam 242; a grab 73; something took him 58; a medium blow 5; gone with no word from the sim 2; a impact 2; a heavy blow 1. After full: a beam 4; gone with no word from the sim 2; something took him 1. Let go: hit 2071; nothing seen 296; guarded 196; perfect-blocked 129; missed 75; stopped after the let-go 31; thrown while still held 19; dropped by his signature 2.
- **easy plain stick.** Stopped by: a beam 408; refused: taken 68; a medium blow 28; a heavy blow 15; refused: late 10; gone with no word from the sim 7; a impact 3; a light blow 2; a blast 1. After full: a beam 102; refused: taken 9; gone with no word from the sim 2; a heavy blow 2; refused: late 2. Let go: hit 4967; nothing seen 460; guarded 443; stopped after the let-go 94; perfect-blocked 92; missed 73; dropped by his signature 6; met a flight strike 3.
- **easy room b.** Stopped by: something took him 95; a beam 77; gone with no word from the sim 4; a impact 2; a medium blow 1. After full: something took him 5; a beam 5; gone with no word from the sim 4. Let go: hit 2234; nothing seen 1003; guarded 511; perfect-blocked 117; thrown while still held 13; stopped after the let-go 11; dropped by his signature 8; missed 2.
- **easy room stick.** Stopped by: refused: late 153; a beam 65; gone with no word from the sim 3; a blast 2; a impact 1. After full: refused: late 114; a beam 18; a blast 2. Let go: hit 3555; nothing seen 1183; guarded 767; stopped after the let-go 64; perfect-blocked 54; dropped by his signature 13; met a flight strike 1.
- **easy close b.** Stopped by: a beam 237; a grab 218; something took him 68; a medium blow 13; a heavy blow 4; stagger 3; a light blow 2. After full: a beam 2. Let go: hit 3365; guarded 230; perfect-blocked 209; missed 178; nothing seen 156; stopped after the let-go 43; dropped by his signature 1.
- **easy close stick.** Stopped by: a beam 344; refused: taken 61; a medium blow 42; a heavy blow 30; a light blow 4; a impact 1. After full: a beam 60; refused: taken 6; a heavy blow 2. Let go: hit 5652; guarded 214; stopped after the let-go 205; perfect-blocked 114; nothing seen 97; missed 21; met a flight strike 3; dropped by his signature 1.
- **medium plain b.** Stopped by: a medium blow 605; a beam 264; a grab 136; something took him 91; a impact 9; gone with no word from the sim 2; brawl zip 1; a light blow 1; a blast 1. After full: a beam 6; gone with no word from the sim 2; something took him 1. Let go: hit 1920; perfect-blocked 872; nothing seen 306; guarded 203; missed 173; stopped after the let-go 56; thrown while still held 11; dropped by his signature 1.
- **medium plain stick.** Stopped by: a beam 336; refused: taken 104; a medium blow 49; refused: late 18; a heavy blow 14; gone with no word from the sim 6; a light blow 3; a blast 1. After full: a beam 230; refused: taken 27; refused: late 5; a heavy blow 4; gone with no word from the sim 2; a light blow 1. Let go: hit 5159; guarded 661; nothing seen 454; perfect-blocked 259; missed 194; stopped after the let-go 152; met a flight strike 38; dropped by his signature 1.
- **medium room b.** Stopped by: a beam 184; something took him 103; a impact 13; a heavy blow 10; brawl zip 7; a medium blow 4. After full: something took him 12; a beam 10. Let go: hit 2173; nothing seen 1060; perfect-blocked 951; guarded 611; stopped after the let-go 27; missed 16; thrown while still held 15; dropped by his signature 6; let go out of reach 2.
- **medium room stick.** Stopped by: a beam 125; refused: late 100; a impact 11; a heavy blow 11; gone with no word from the sim 11; refused: taken 3; a blast 1. After full: refused: late 50; a beam 21; a impact 3; refused: taken 1. Let go: hit 4367; guarded 1452; nothing seen 903; perfect-blocked 160; stopped after the let-go 102; met a flight strike 69; dropped by his signature 14.
- **medium close b.** Stopped by: a medium blow 879; a grab 220; a beam 194; something took him 57; a heavy blow 13; brawl zip 5; a light blow 1. After full: a beam 2. Let go: hit 2246; perfect-blocked 937; missed 199; guarded 158; nothing seen 108; stopped after the let-go 38; thrown while still held 1.
- **medium close stick.** Stopped by: a beam 264; refused: taken 92; a heavy blow 64; a medium blow 50; a light blow 5; a blast 1; refused: late 1. After full: a beam 174; refused: taken 20; a heavy blow 2; refused: late 1. Let go: hit 5827; guarded 274; perfect-blocked 266; stopped after the let-go 196; missed 82; nothing seen 81; met a flight strike 63; let go out of reach 4; dropped by his signature 1.

