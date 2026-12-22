# juggle-doc-tidy: two lines of tidying (Simulation, 2026-12-21)

The EP's word of 21 December, after the walls-desync fix landed. No code changes. The patch applies on 4cf921007.

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `juggle-doc-tidy.patch` | c6a524c8 | `sim/core/juggle.gd`, `docs/architecture/intent-v5.md` | Simulation's |

- **`sim/core/juggle.gd`:** Encounter's walls-sends grant put `SimJuggle._sender` between `_meet`'s doc comment and `_meet`, so that comment read as `_sender`'s. `_sender` and its own line now come first, and the comment sits on `_meet` again. Only the order changes.
- **`docs/architecture/intent-v5.md`:** the line "`web_parity` covers the new paths once a golden key uses them" goes. `web_parity` was retired with the browser version (ADR 0016).

## Gates

On a one-commit copy of 4cf921007 with the patch, one Godot at a time, below normal:
- juggle_check: 0 failed;
- meet_check: 0 failed;
- the CI data and sim jobs: 46 of 46.

No hashed state, no data, no check rows changed.
