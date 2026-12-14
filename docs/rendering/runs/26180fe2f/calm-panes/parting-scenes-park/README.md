# parting-scenes: two players who part, and where a body is really drawn (Rendering, 2026-12-13)

**Two players who fly apart are now in the standing flash set, and every camera reading can measure what the player sees.** Until now no clip had ever read a parting: in the other two-player clips the split screen never opens. Tools only; no frame of the game changes. Asked for by the EP at the gate on calm-panes (`docs/rendering/runs/26180fe2f/calm-panes/`).

| File | What it changes | Whose |
| :--- | :--- | :--- |
| `parting-scenes.patch` | `render/tools/` and `docs/rendering/README.md` | Rendering's |
| `tools-grant.patch` | `sources.json`, the held-camera self-test, `flash-check.md`, one step in `ci.yml` | **Tools', needs a grant** |

Apply both together: the self-test reads the scenes' names out of the hook. Made on `7e32a58cc`; both apply on a clean copy of `106995a8d`, and the check and the three self-tests pass there.

## What's in it

- **`DrawnPlace`** (`render/tools/drawn_place.gd`) gives the point of the screen a body is drawn at, on the round world. It copies the shader's sum and calls nothing of the camera's, so a fault in either shows.
- **`drawn_place_check.gd`** holds it to eleven captured pictures, the engine's own lens and the shader's text. The flat sum runs beside it and must fail. About a second; in CI with the grant.
- **`two_player_read.gd`** reads two players on the same matches for the camera as it ships and for the same camera with any of its switches off: who is drawn off the picture and how high up, how far the camera's own sum is out, sizes, what the interface covers, sudden moves. It replaces the two scripts kept in the records of calm-two.
- **Two scenes in the capture hook:** `pileon2apart`, where the two part every eight seconds and come back, and `pileon2scatter`, where each wanders off when they like.
- **Two clips,** which makes ten: `pileon-apart-night-2p` (fails on main, owner Camera) and `pileon-scatter-night-2p` (passes).

## Checked

| | |
| :--- | :--- |
| `drawn_place_check` | passed, through `tools/gate.mjs --verdict` as CI runs it; a copy made to fail is refused; a point in the middle of the list is 0.7 px out, the worst 16, the flat sum 184 or more high up |
| The clip through `run-pixels.mjs` | reads 4 at the worst, the same as my own captures; all 3,000 frames are the same files |
| Its retake | the camera held, 2 at both sizes: Camera |
| `held-camera`, `run-pixels` and `release-pass` self-tests | passed (68, all, 162) |
| `two_player_read` on main, three scenes | `readings.txt` in the record; main reads the same alone and beside a second camera |

## Limits

- `DrawnPlace` leaves out the few units that lift a body's feet onto the drawn ground.
- What the interface covers is read off 1280 by 720. If the interface moves, the boxes in `two_player_read.gd` must too.
- The clips' readings are for the fights at `26180fe2f`. `dd95bc81b` has since changed how a charge let go in a brawl behaves, so the numbers may move.
- A record of a build that carries Pile-On now needs ten clips, about seven more minutes.
