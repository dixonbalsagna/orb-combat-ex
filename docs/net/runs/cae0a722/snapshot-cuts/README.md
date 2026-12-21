# snapshot-cuts: cheaper rollback saves and restores (cuts 2 and 3)

Netcode, 2026-12-21. Plan: `docs/net/plans/snapshot-cuts.md` (from Simulation's `docs/sim/snapshot-cost.md`), on top of Simulation's
cut 1. One patch, `snapshot-cuts.patch`, of Netcode's own files only. There is no grant and no CI line in it.

| File | Lines |
|---|---|
| `net/snapshot.gd` | +204 −23 |
| `net/tools/rollback_check.gd` | +123 (the rows) |
| `docs/net/rollback.md` | +19 −2 (sections 2, 3 and 6) |
| `docs/net/plans/snapshot-cuts.md` | +14 −1 (built, and the timings) |

Built and gated on main 98b4bc2d7, then re-cut on main bd0cd1e41. Between the two only `docs/net/rollback.md` moved (net-ci-exit-stall's
passage), and no sim state changed (only checks). The patch has 0 CR bytes (counted with node). `git -c core.autocrlf=false apply` on
HEAD's four files gives the gated files byte for byte.

## What it does

- **Cut 2: a fighter's owned sub-objects are copied in place.**
  - Simulation's cut 1 lists thirteen fields in `Fighter`'s `SNAPSHOT` `"owned"` rule: `act`, `input`, `style` and ten more.
  - The generated copier now copies each one straight into the destination's own object of that class: no identity map, no pool, no
    dispatch.
  - A pooled fighter copy keeps its children, so a steady save allocates nothing.
  - The class is checked exactly. An object of another class, a subclass included, takes the ordinary copy.
- **Cut 3: a restore writes into the live objects.**
  - A snapshot keeps its take's map. Restored into the state it was taken from, each copy is written back into the live object it came
    from.
  - A host's reference to a fighter stays good across a rollback.
  - An object removed since the save comes back, and one made since drops out.
  - A rollback allocates nothing and takes nothing from the pool.
  - Restored into any other state, it fills new or pooled objects as before.
- **The guard.** `aliasAudit` now checks the owned rule's promise. It reports any second path to an owned object, an object of another
  class, and a rule naming no class of the state.
- **The off switch.** `NetSnapshot.inPlaceOff` turns both cuts off, for tests and timing. A pool used under the other setting is
  cleared first.
- **The rows.** `rollback_check` runs the snapshot rows (`_snapRows`) after every setup's sessions:
  - the new copy, the classic one and the reflective one are equal field by field, and `aliasAudit` is clean;
  - an in-place restore after other play equals the classic copy and keeps the live fighter;
  - the replayed gameplay hash equals the straight run's.
  - `--negative-control` adds four breaks they must catch: owned alias, owned subclass, skip a field, in-place miss.

## Timing (2026-12-21, a quiet window)

Cuts 2 and 3 against the classic copy (`inPlaceOff`), both on cut 1. One headless process, with rounds alternating between the two:
200 and 300 rounds in two runs, 900 ticks into a bots' match. Floors, with the medians within a few percent:

| | Pile-On, 13 bodies (Orb's trial switches) | duel |
|---|---|---|
| a steady save | 672 to 447 µs (−33%) | 164 to 136 µs (−17%) |
| a restore | 702 to 489 µs (−30%) | 198 to 178 µs (−10%) |
| a save right after a restore | 970 to 426 µs (−56%) | 214 to 122 µs (−43%) |

Simulation's slow save after a restore (about 0.3 ms) is gone with the cuts. The probe was a scratch script and is not in the patch.

## Gate

Every run was headless, through `tools/godot-run.sh` with a fresh data folder, below normal priority.

**1. Main 98b4bc2d7 with the patch: 90 runs.** All ended with exit 0 and 0 script errors. FAIL lines appear only in the ten negative
controls' outputs, and each control's verdict is the expected one.

| Runs | What |
|---|---|
| `rollback_check`, 27 | Every CI setup with its control (duel, fights2 and its trade, field, the AI, takeover, drop), plus Pile-On (2 seeds, 900 ticks) and its control |
| Netcode's checks, 30 | `desync_check` 10, `lan_cards` 4, and 2 each of `lan_check`, `two_pc_check`, `moments_check`, `transport_check`, `delay_check`, `spectator_check`, `swing_check` and `word_check` |
| Simulation's and Encounter's users of `NetSnapshot`, 33 | `fork_check`, `two_states_check`, `cross_check`, `cross_end_check`, `cross_rules_check`, `fights_check`, `frame_check`, `juggle_check`, `loop_check`, `memo_check`, `power_check`, `rings_check`, `box_turn_check` and `ceil_check`, each with its control. Also `kick_check`, `places_check`, `well_check`, `horde_check` (1039 s) and `parity.gd`, whose golden check passed with every slice identical |

**2. Main bd0cd1e41 with the patch (the patch as parked).**

| Run | Result |
|---|---|
| `rollback_check`, duel (`lan,p80j,p200`) and its control | PASS, 1800 hash comparisons. Control: 8 of 8 breaks caught, the four snapshot breaks among them |
| `rollback_check --setup=pileon` and its control | PASS. Control: 8 of 8 caught |
| `rollback_check --setup=field`; `desync_check --setup=trial`; `fork_check` | PASS; PASS; 0 failed |
| `brink_fair_check`, `own_ending_check`, `globe_check`, `landmarks_cache_check` (these save and restore too; CI runs them through the director and world runners) | 0 failed each |
| The data job's 48 steps (`git ls-files` read from a scratch index) | All ok |
| `node tools/content-screen.mjs --root <the copy>` | 0 hits |

**3. The same in Orb's full state** (`node tools/orb-state.mjs`, 57 keys):

| Run | Result |
|---|---|
| `hud_check` (13 of its rows save and restore) | 9334 checks, 0 failed |
| `lan_cards` and its control | 0 failed; the control PASS |
| `desync_check` (with and without `--ai-timers`), each with its control | PASS; controls 10 of 10 caught |
| `rollback_check --setup=pileon` | PASS |
| `spectator_check` and its control | The control PASS. The check itself fails `runs leak objects (3088 more)`, and **so does unpatched main in Orb's state, with the same count**. This was there before the patch. CI runs this check only in the default state, where it passes |

## Notes for landing

- **No CI line plays `rollback_check --setup=pileon`.** So the snapshot rows run on CI's setups (duel, fights2, field, the AI, takeover,
  drop) but never on Pile-On's 13 bodies, where the owned children are most numerous. Suggest Tools add the two lines the gate used:
  - `rollback_check.gd -- --setup=pileon --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120`;
  - its negative control, `--setup=pileon --seeds=2 --ticks=600 --hash-every=30 --profiles=p120,far --negative-control`.
  - The first took 65 s here.
- **The web parity workflow** doesn't run on a push to `net/**`; it runs nightly. The generated copier is compiled at run time in the
  browser too, so read its next nightly run.
- **`qa/godot/ai_compare.gd`** (QA's tool, not in CI) also saves and restores. It wasn't run.
- **Risk (from the plan).** An owned object shared somewhere later (a director holding a fighter's `act`) would split on a copy.
  `aliasAudit` catches it in every `rollback_check` setup, but not in a match no setup plays. A new owned field should come with its
  audit.
- **Found on the way, not from this patch.** In Orb's full state, `spectator_check` leaks 3088 objects over its four matches (a straight
  run and three spectated sessions), on main as on the patch. Something an Orb's-state switch adds to a duel isn't freed when a match
  ends. In the game that's memory that grows with each match played. Netcode can find which switch and which objects if the EP wants.
