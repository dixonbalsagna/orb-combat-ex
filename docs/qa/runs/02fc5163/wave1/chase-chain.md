# The chase chain by the kind of send that opened it (the scripted tapper, slot 0, Medium, main 02fc5163; 96 matches a column: seeds 1001 and 2001, 24 a cell-arm, both arms)

The tapper walks at the foe, taps X for 3 ticks every 18, and holds B for 50 ticks every 150 (a heavy, the blow that sends most). A chain is the run of taps after one of his own sends, each inside 40 ticks of the last. The computer never taps (data/director/interrupts.json chase.tap: the AI doesn't use it). A first batch with X taps alone gave 7 and 3 chains in 48 matches and was dropped for that.

**Chase chain by send kind, the tapper's own sends, switches off** (96 matches, 48 chains; a chain is the taps after one send, each inside 40 ticks of the last)

| Send kind | chains | links: median / most | catches a chain: mean | chains of 3 or more links | ends: catch / landing / stopped or teched |
| :--- | :--- | :--- | :--- | :--- | :--- |
| DRIVE DOWN | 23 | 2 / 4 | 1.70 | 30% | 39 / 6 / 0 |
| UPPERCUT | 10 | 4 / 4 | 2.60 | 60% | 26 / 1 / 0 |
| SMASH ACROSS | 6 | 4 / 4 | 2.67 | 50% | 16 / 0 / 0 |
| PROP SMASH | 3 | 4 / 4 | 4.00 | 100% | 12 / 0 / 0 |
| DOWNHILL | 2 | 4 / 4 | 3.00 | 50% | 6 / 0 / 0 |
| CLIFFSIDE | 2 | 2 / 2 | 2.00 | 0% | 4 / 0 / 0 |
| SKIM ASHORE | 1 | 4 / 4 | 4.00 | 100% | 4 / 0 / 0 |
| BUILDING SMASH | 1 | 1 / 1 | 1.00 | 0% | 1 / 0 / 0 |
| all | 48 | 2 / 4 | 2.25 | 44% | |

**Chase chain by send kind, the tapper's own sends, switches on** (96 matches, 51 chains; a chain is the taps after one send, each inside 40 ticks of the last)

| Send kind | chains | links: median / most | catches a chain: mean | chains of 3 or more links | ends: catch / landing / stopped or teched |
| :--- | :--- | :--- | :--- | :--- | :--- |
| DRIVE DOWN | 22 | 2 / 4 | 2.14 | 45% | 47 / 6 / 0 |
| UPPERCUT | 10 | 1 / 4 | 1.60 | 10% | 16 / 0 / 0 |
| SMASH ACROSS | 9 | 4 / 4 | 3.00 | 67% | 27 / 1 / 0 |
| PROP SMASH | 5 | 4 / 4 | 3.20 | 80% | 16 / 0 / 0 |
| CLIFFSIDE | 4 | 4 / 4 | 2.75 | 75% | 11 / 1 / 0 |
| DOWNHILL | 1 | 1 / 1 | 1.00 | 0% | 1 / 0 / 0 |
| all | 51 | 2 / 4 | 2.31 | 47% | |
