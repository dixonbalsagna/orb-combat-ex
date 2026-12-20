# juggle-pools: blows at a broken body draw Combat's pieces

Animation, 2026-12-20. Found in the first real run of the juggle. Picture only, inert until `juggle.enabled`. Animation's paths only, no grant.

## The fault

A seat's blow at a broken body was still drawn from the general strike lists, not from Combat's four juggle pools (`brawl.juggle.air`, `brawl.juggle.ground`, `brawl.slam`, `brawl.slam.down`), which are the sets Combat screened as strings on one body. So a catch could show an uppercut, a stomp or a drop kick, and in two 60-second matches a seat drew one of its last two pieces on a body again 7 and 4 times (Combat's hard rule says never).

`DirHorde.jugPiece` records its own pick at contact, and nothing sends it to the picture. The picture has to pick at the press.

## The change

`AnimFighter._pool_pick`: at a broken body, the piece comes from Combat's pool for the seat's fighter, never one of the last two that seat drew at that body, with the rising and downed-body rows as before. A slam walks its pool from the first piece (B `brawl.slam`, stick down `brawl.slam.down`), so the first slam looks as it did. Before the pieces are baked the old rows stand.

## Checked

- One new row in `_test_horde_juggle`: 15 blows at one body (air, ground, both slams), all from the pools, none repeating one of the last two. It fails on the old code.
- Two real two-seat matches: repeats 7 and 4 before, 0 after. Contact at a broken body unchanged (median 13 to 14 units, within 36 nine times in ten).
- `--set=push` on main's data and in Orb's state: see the report.

## Apply

`git -c core.autocrlf=false apply docs/animation/pending/juggle-pools/juggle-pools.patch`
