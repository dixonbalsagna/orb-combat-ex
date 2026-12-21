# Pile-On trial rows with the juggle on (CI fix, 2026-12-21)

The fix for three CI failures on 2fd696494, after the six Pile-On rows put the juggle on in Orb's state (ff7ef3276):
- Network checks 2: "with the pack landing off on one PC, the Pile-On trial row must find the PCs out of step";
- Network checks 2: the same for the fall flight;
- Network checks 4: "lan, Pile-On trial: every kind of NetTrial.NEEDS_PILE_ON happened (none of roofs, roofHits)".

Apply on main 16bf1e139 (or later; it touches only these two files):

    git -c core.autocrlf=false apply docs/net/pending/pileon-juggle-rows/pileon-juggle-rows.patch

It changes `net/tools/lan_check.gd` and `docs/net/trial-setup.md`, both Netcode's. It needs no grant, no data change and no new file.

## The cause: the juggle, not batch 2's buildings

With the juggle on, a body a heavy fells is broken open and juggled (`DirHorde._break`), not sent by the fall (`DirHorde._fell`). Three things follow.

- **Roof sends are rare.** A roof send now comes only from a heavy break whose launch picks ROOF SMASH. In lan's 1,200 ticks at seed 2, the 12 heavy breaks picked UPPERCUT 6 times, DRIVE DOWN 3 and PROP SMASH 3, so there was no roof send. p120's run had 4.
- **The pack landing never acts.** `WorldBrunt.packScope` reads only a felled body in phase 6. A juggled body is in phase 8.
- **The fall flight's test lever misses the juggle's carry.** `DirHorde.noCarryForTests` holds the carry at the fall (horde.gd, `_fell`) but not the one at a juggle's break (horde.gd, `_break`: `if S.fallOn:`).

The same rows with the juggle off by the setup, on d5e1a42ab (batch 2 in):
- the straight rows passed, with 2 roof sends into a house on lan, 37 landings and 24 carries;
- every control passed: the pack landing was found out of step at tick 180, and the fall flight at tick 120.

## The fix

- **Orb's state (the juggle on).** The straight rows are unchanged: lan and p120, digests and full SimHash, a flying body and an eased entrance across a rollback on p120. Two rows change:
  - a new row checks that both PCs' matches have the juggle on (`S.jugOn`);
  - on lan, every kind of `NEEDS_PILE_ON` must happen except roof sends (`PILE_ON_JUGGLE_RARE`). Their counts are still printed.
- **One more lan run, with `"juggle": false` in the host's setup.** The joiner adopts it (`PILE_ON_NO_JUGGLE`; `SimJuggle.onFor` reads the setup first). Both matches must have the juggle off, the PCs must agree, and every kind must happen, roof sends into a house among them. It adds about 25 s to Network checks 4.
- **The negative control.** The pack landing's and the fall flight's rows play with the juggle off, where their levers act. The kept target, the ballistic shots, the roof send, the far flat out and the eased entrance stay in Orb's state, and all of them still find the PCs out of step there.

## Gated on main 16bf1e139 plus the patch, in a scratch tree

| Run | Result |
|---|---|
| `lan_check --ticks=1200` | 0 failed (645 s, below normal) |
| `lan_check --ticks=1200 --negative-control` | 0 failed (311 s) |

The full run, Pile-On lines:
- **lan (juggle on):** 0 roof sends, 12 landings, 20 carried, 208 eased ticks, 7 heap records.
- **p120 (juggle on):** 4 roof sends (2 into a house), 21 carried; a flying body crossed a rollback and an eased entrance was restored.
- **lan (juggle off by the setup):** 4 roof sends (4 into a house), 26 landings, 22 carried, 279 eased ticks.
- **The hello rows:** all five still refuse a build without the switch, on the "files" card.

The negative control, the tick at which the PCs were found out of step:

| Switch off on the second PC | Juggle | Found at tick |
|---|---|---|
| The kept target | on | 60 |
| The ballistic shots | on | 120 |
| The roof send | on | 60 |
| The pack landing | off (by the setup) | 180 |
| The fall flight | off (by the setup) | 120 |
| The far flat out | on | 300 |
| The eased entrance | on | 60 |

Before the fix, on the same tree's code (d5e1a42ab, probe), the juggle-on control found neither the pack landing nor the fall flight. That was the CI failure.

The patch has 0 CR bytes, counted with node. It applies cleanly to HEAD's two files, and the result is byte-identical to the gated tree.

## For other owners (not needed for this fix)

- **The pack landing is dead in Orb's state.** It holds back only a phase-6 landing, and every heavy-felled body is now juggled. Whether it should also hold back a juggled body's landing is for World and Encounter to decide.
- **`noCarryForTests` doesn't hold the juggle's carry.** Camera's `pile_calm_check` and Animation's `anim_check` use it for their "carry false" runs. With the juggle on, those runs still carry at a break. That may explain part of Camera's red row in Orb's full state 6. This is a guess and I haven't checked it.
