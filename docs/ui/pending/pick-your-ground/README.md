# Pick your ground: the sheet in the setup

UI & UX, 2026-12-22. Built to [pick-your-ground.md](../../pick-your-ground.md) and World's call ([pick-a-kind.md](../../../world/pick-a-kind.md)).

| File | What | Folders |
| :--- | :--- | :--- |
| `pick-your-ground.patch` | The sheet, the row, the card, the words, seven small pictures, the check rows | `ui/`, `docs/ui/`, `localization/pseudo/ui/data/` |
| `grant-host.patch` | The lines the menu cannot reach: the host says which planet the choices make, and the joining PC is told the pick | `render/core/`, `net/` |

Apply the first with `git apply --binary` (it carries the pictures), then the grant.

**It shows nothing until both** `data/biomes/starts.json` says `enabled` and `sim/world/starts.gd` is there (World's). Without the grant it also shows nothing. Off, every screen and every match is as before; the rows check that.

**It cannot play on the tile ground yet** (the default in Orb's copy), so the grant keeps it off there (`PICKED_RING_ON_TILES := false` in `render/core/main.gd`). Two things stop it, seen in a run of the real game with a stand-in job:

1. `RenderTileGround.setup_of` erases `setup.arena`, which is how World's call names the ring.
2. With the arena kept, any picked ring (a full 4,800 columns too) gets no field line: `sim/world/planet_world.gd` `_begin` skips a ring that carries `st`. The planet's own ring gets one.

That is World's and Rendering's to settle. Not tried with the tile ground off.

**The check rows** use a stand-in for World's job (`FakeStarts` in `ui/tools/hud_check.gd`): `job`, `step`, `kinds`, `start` as World's page has them. When the real one lands, one look with it is owed: the time the planet takes to read, and that `arena` is taken by the sim as it comes.

**The pictures** are cut from Art's `rock-kinds.png` (448x163 each), so Art owns how they look.
