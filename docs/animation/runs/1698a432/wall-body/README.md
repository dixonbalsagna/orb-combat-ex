# wall-body (Animation, 2026-12-21): the body at a building

Orb's ballistic ask, the body's side, for the copy with bodies crashing into buildings (meet on, solid walls off). How it works and what it does not do: `docs/animation/wall-body.md` (inside the patch). Draws only with the meeting on (`S.meetOn`); it never reads `wallsOn`.

    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/wall-body/wall-body.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/wall-body/wall-body-schema.patch

The two land together (the data job refuses a data file with no schema).

| Patch | Owner | What |
| :--- | :--- | :--- |
| `wall-body.patch` | Animation | wave `wall1` (14 poses), `data/anim/wall_body.json`, the layer in `anim_fighter.gd`, the event in `render_anim.gd`, `_test_wall_body` (in `push`), the page |
| `wall-body-schema.patch` | **Tools (grant)** | `tools/schemas/anim-wall-body.schema.json`, its row in `map.json`, 3 invalid cases |

`--no-wall-body` is the before. No sim file is touched.
