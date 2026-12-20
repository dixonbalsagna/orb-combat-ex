# juggle-layer (parked 2026-12-20): the broken body's juggle, the slam, the guard and the seat's slam piece

Step 2 of `docs/animation/juggle-plan.md`. **Goes on top of `juggle-poses/`.** What it draws is in `docs/animation/juggle.md` (added by the patch).

Until the sim sends the juggle's cues, a horde match is drawn exactly as before (checked). It builds and runs on main without Encounter's or Simulation's parts.

| Patch | Owner | What |
| :--- | :--- | :--- |
| `juggle-layer.patch` (sha1 `d146e483cc06cb19e9485bb684e4f98b428d32a0`) | Animation | `anim_fighter.gd`, `render_anim.gd`, `data/anim/horde.json` (`juggle`), `anim_check.gd` (`_test_horde_juggle`, in the push set), `docs/animation/juggle.md` |
| `juggle-layer-schema.patch` (sha1 `11626dc9955b287a333653459b8c6a1070bc4e8e`) | **Tools grant** | `tools/schemas/anim-horde.schema.json`: the optional `juggle` table. Lands with the other; the data job fails without it |

Apply order with the other parks: any of `body-forms/`, `heavy-chambers/`, then `juggle-poses/`, then these two. All five apply on main together.

## Checked

- `_test_horde_juggle`: 22 checks, 0 failed, alone and on the five-park stack. With the `juggle` table removed, its rows fail.
- The push set passed on the shipped data (68 sections, 11,964 checks) and in Orb's state (68 sections, 11,624 checks). After that run two things changed, with the juggle check re-run: a tidy of one condition, and the check's own list lines moved clear of the other parks.
- `--parts-selftest` 0 failed on the stack. `validate.js` 0 errors, self-test passed, both ratchets ok, determinism lint ok, content screen 0 hits, no CR bytes.

## Before it counts as done

No real juggle has played: the check stages a body by hand and says Encounter's proposed cues itself. When Encounter's and Simulation's parts are in: a real run, the look gate (side by side, both flash modes) and a clip with the buttons shown.
