# The pack landing's control back in Orb's state (follow-up to 4c5acaa11, 2026-12-21)

A small follow-up to pileon-juggle-rows (4c5acaa11). After it, World's b79775e46 made `WorldBrunt.packScope` read a juggled body (phase 8) as well as a felled one (phase 6). The pack landing now acts with the juggle on, so:
- its negative control row goes back to Orb's state (the juggle on);
- the text saying it "never acts on a juggled body" is corrected in `lan_check.gd`'s header, `_buildSwitches`' comment and `docs/net/trial-setup.md`.

Nothing else changes:
- The fall flight's control stays with the juggle off. `DirHorde.noCarryForTests` still holds only the carry at a fall (`_fell`), not the one at a juggle's break.
- The juggle-off lan run stays, for the roof sends.

Apply on main 98b4bc2d7 or later:

    git -c core.autocrlf=false apply docs/net/pending/pileon-pack-landing/pileon-pack-landing.patch

It touches only `net/tools/lan_check.gd` (one row's setup keys, `PILE_ON_NO_JUGGLE` → `{}`, plus comments) and `docs/net/trial-setup.md`. Both are Netcode's. No grant.

## Gated on main 98b4bc2d7, in a scratch tree

| Run | Result |
|---|---|
| `lan_check --ticks=1200 --negative-control` | 0 failed (246 s) |
| `lan_check --ticks=1200` | 0 failed (557 s, below normal) |

The negative control, the tick at which the PCs were found out of step:

| Switch off on the second PC | Juggle | Found at tick |
|---|---|---|
| The kept target | on | 60 |
| The ballistic shots | on | 120 |
| The roof send | on | 60 |
| The pack landing | **on (Orb's state)** | 240 |
| The fall flight | off (by the setup) | 120 |
| The far flat out | on | 300 |
| The eased entrance | on | 60 |

The full run's Pile-On lines:
- **lan (juggle on):** 1 roof send (1 into a house), 7 landings, 22 carried.
- **p120 (juggle on):** 2 roof sends (1 into a house), 18 carried; a flight and an eased entrance crossed a rollback.
- **lan (juggle off by the setup):** 4 roof sends (4 into a house), 26 landings, 22 carried.
- **The hello refusals:** all five hold.

The gated tree's code equals the patched file's code. The comment lines were reworded after the gate; no code line differs. The patch has 0 CR bytes, counted with node, and applied to HEAD's two files it gives exactly the files built for it.
