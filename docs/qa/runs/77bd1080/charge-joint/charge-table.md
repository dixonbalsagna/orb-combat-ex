## The cost: the player who only charges wins at most 55% at Medium (Easy is reported, and should stay above Medium)

| Level | Player | B: won | Stick: won | Line |
| :--- | :--- | ---: | ---: | ---: |
| easy | plain | not run | not run | reported |
| easy | room | not run | not run | reported |
| easy | close | not run | not run | reported |
| medium | plain | 75.0% of 60 **over** | 23.3% of 60 | 55% |
| medium | room | 30.0% of 60 | 20.0% of 60 | 55% |
| medium | close | 26.7% of 60 | 18.3% of 60 | 55% |

Draws and matches that hit the time cap count as not won.

## Spacing: with room 90 in 100 reach full; at arm's length a charge is stopped at least twice as often

| Level | Hand | Room: reach full | Room: stopped | Arm's length: stopped | Holds |
| :--- | :--- | ---: | ---: | ---: | :--- |
| easy | b | none of 0 | none | none of 0 | not read |
| easy | stick | none of 0 | none | none of 0 | not read |
| medium | b | 93.4% of 5131 | 5.8% | 27.1% of 5108 | room yes, twice yes |
| medium | stick | 96.6% of 6741 | 3.2% | 9.8% of 6865 | room yes, twice yes |

## Every arm

| Arm | Matches (won, lost, draw, time cap) | Holds tried | Charges begun | Reached full | Stopped before the let-go | ... after full | Mean gap at start, bh |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| medium plain b | 60 (45, 15, 0, 0) | 8105 | 5097 | 68.5% | 24.4% | 19 | 1.9 |
| medium plain stick | 60 (14, 46, 0, 0) | 11605 | 7263 | 87.9% | 9.7% | 352 | 2.5 |
| medium room b | 60 (18, 42, 0, 0) | 7618 | 5131 | 93.4% | 5.8% | 21 | 6.2 |
| medium room stick | 60 (12, 48, 0, 0) | 8053 | 6816 | 95.5% | 3.2% | 58 | 5.7 |
| medium close b | 60 (16, 44, 0, 0) | 6334 | 5108 | 63.1% | 27.1% | 6 | 0.3 |
| medium close stick | 60 (11, 49, 0, 0) | 7216 | 6865 | 86.1% | 9.8% | 331 | 0.5 |

## Met a flight strike (a stick charge spent stopping one: landed, not stopped)

A charge that met one before full is left out of the "reach full" share above.

| Stick arm | Met, in all | A match | At the top stage | Share of the player's damage |
| :--- | ---: | ---: | ---: | ---: |
| medium plain stick | 43 | 0.72 | 9 (20.9%) | 1.1% |
| medium room stick | 77 | 1.28 | 2 (2.6%) | 3.0% |
| medium close stick | 71 | 1.18 | 18 (25.4%) | 1.7% |
| every stick arm | 191 | 1.06 | 29 (15.2%) | 1.7% |

## His signature dropping a blow already let go (rulings section 4: back to Game Design over 1 in 50)

22 of 31576 released charges (0.1%): 22 on their way in, 0 in a brawl.

**Faults to flag** (no charge should end this way): on the way 1.

## Holds answered at once by a planned exchange (no charge: not counted as begun or stopped above)

- medium plain b: 203 of 8105 holds tried (2.5%).
- medium plain stick: 213 of 11605 holds tried (1.8%).
- medium room b: 438 of 7618 holds tried (5.7%).
- medium room stick: 154 of 8053 holds tried (1.9%).
- medium close b: 80 of 6334 holds tried (1.3%).
- medium close stick: 35 of 7216 holds tried (0.5%).

## Lost with no cue from the sim (seen only in its state; charge-causes is to name them)

- medium plain b: 0 of 5097 charges begun (0.0%). The sim's debug line: none.
- medium plain stick: 17 of 7263 charges begun (0.2%). The sim's debug line: no word from the sim either 17.
- medium room b: 0 of 5131 charges begun (0.0%). The sim's debug line: none.
- medium room stick: 35 of 6816 charges begun (0.5%). The sim's debug line: no word from the sim either 35.
- medium close b: 0 of 5108 charges begun (0.0%). The sim's debug line: none.
- medium close stick: 0 of 6865 charges begun (0.0%). The sim's debug line: none.

## Back to Game Design (rulings sections 3 and 4)

No trigger is met.

## Released charges that were dodged or fell short, and blows that went after a rival who left (rulings section 6)

- medium plain b: of 3855 let go, dodged 39 (1.0%), out of reach 43 (1.1%). Went after him (why he left / how it ended): zip / missed: reach 9; apart / stopped after the let-go 4.
- medium plain stick: of 6519 let go, dodged 42 (0.6%), out of reach 164 (2.5%). Went after him (why he left / how it ended): apart / stopped after the let-go 6.
- medium room b: of 4834 let go, dodged 1 (0.0%), out of reach 18 (0.4%). Went after him (why he left / how it ended): apart / stopped after the let-go 23; zip / missed: reach 16; flight / hit 1.
- medium room stick: of 6520 let go, dodged 0 (0.0%), out of reach 0 (0.0%). Went after him (why he left / how it ended): apart / stopped after the let-go 77.
- medium close b: of 3725 let go, dodged 20 (0.5%), out of reach 47 (1.3%). Went after him (why he left / how it ended): apart / stopped after the let-go 7; zip / missed: reach 1.
- medium close stick: of 6123 let go, dodged 12 (0.2%), out of reach 81 (1.3%). Went after him (why he left / how it ended): apart / stopped after the let-go 5.

## What stopped them, and what the ones let go did

- **medium plain b.** Stopped by: a medium blow 654; a beam 272; a grab 201; launch 105; a heavy blow 5; a blast 3; a light blow 1; a impact 1. After full: a beam 15; launch 4. Let go: hit 1868; perfect-blocked 795; missed 546; nothing seen 274; guarded 187; stopped after the let-go 76; missed: dodged 39; let go out of reach 34; missed while still held 15; thrown while still held 10; missed: reach 9; dropped by his signature 3.
- **medium plain stick.** Stopped by: a beam 378; launch 155; a grab 76; a medium blow 52; a light blow 20; refused: late 6; a heavy blow 5; a blast 4; a impact 3; gone with no word from the sim 2. After full: a beam 284; launch 65; a heavy blow 1; gone with no word from the sim 1; a impact 1. Let go: hit 3752; missed 1177; nothing seen 669; guarded 431; perfect-blocked 183; let go out of reach 164; stopped after the let-go 97; met a flight strike 43; thrown while still held 43; missed: dodged 42; dropped by his signature 4.
- **medium room b.** Stopped by: a beam 181; launch 87; a impact 13; a heavy blow 6; brawl zip 4; a medium blow 4; a grab 1; a blast 1. After full: launch 17; a beam 4. Let go: hit 1867; nothing seen 920; perfect-blocked 742; guarded 585; missed 560; stopped after the let-go 123; missed: reach 18; thrown while still held 12; dropped by his signature 4; missed while still held 2; missed: dodged 1.
- **medium room stick.** Stopped by: a beam 107; launch 69; a grab 19; gone with no word from the sim 8; a impact 6; a heavy blow 6; a blast 3; stunned 1. After full: launch 39; a beam 17; a impact 1; gone with no word from the sim 1. Let go: hit 3811; nothing seen 1271; guarded 1019; stopped after the let-go 191; perfect-blocked 133; missed 86; met a flight strike 77; thrown while still held 77; dropped by his signature 9.
- **medium close b.** Stopped by: a medium blow 880; a grab 212; a beam 203; launch 71; a heavy blow 11; a impact 3; brawl zip 2; a blast 1. After full: a beam 4; launch 2. Let go: hit 2089; perfect-blocked 931; missed 341; guarded 145; nothing seen 109; let go out of reach 46; stopped after the let-go 43; missed: dodged 20; missed: reach 1.
- **medium close stick.** Stopped by: a beam 316; launch 146; a grab 75; a medium blow 54; a heavy blow 47; a light blow 25; a blast 8. After full: a beam 255; launch 72; a heavy blow 3; a light blow 1. Let go: hit 4085; missed 1325; guarded 187; stopped after the let-go 185; perfect-blocked 176; let go out of reach 81; met a flight strike 71; thrown while still held 71; nothing seen 70; missed: dodged 12; dropped by his signature 2.
