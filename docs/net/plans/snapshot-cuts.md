# Cheaper snapshots: cuts 2 and 3 (Netcode's plan, 2026-12-22)

From Simulation's `docs/sim/snapshot-cost.md`, on the EP's brief. **Built 2026-12-21** on main 98b4bc2d7, after Simulation's cut 1: `net/snapshot.gd`, with the rows and controls in `rollback_check` (docs/net/rollback.md sections 2, 3 and 6). Where the build differs from this plan:
- The rows build their own straight run and replay its inputs, rather than reusing the session's straight run.
- `aliasAudit` also reports a rule that names no class of the state.
- A pool kept across a change of `inPlaceOff` is cleared first.

**Measured (2026-12-21).** Cuts 2 and 3 against the classic copy (`inPlaceOff`), both already on cut 1, in one headless process at a quiet time on this PC. Rounds alternated between the two, 200 and 300 rounds in two runs, 900 ticks into a bots' match. Floors, with the medians within a few percent:

| | Pile-On, 13 bodies (Orb's trial switches) | duel |
|---|---|---|
| a steady save | 672 to 447 µs (−33%) | 164 to 136 µs (−17%) |
| a restore | 702 to 489 µs (−30%) | 198 to 178 µs (−10%) |
| a save right after a restore | 970 to 426 µs (−56%) | 214 to 122 µs (−43%) |

Simulation's slow save after a restore is gone: the classic copy's runs about 0.3 ms over its steady save, and the in-place one's is no slower than its steady save. Simulation's −42% and −56% (below) were for all three cuts against the copy before cut 1, so they don't compare directly with these.

**Why.** In a dense Pile-On with 13 bodies, a rollback save (`NetSnapshot.take`) costs about 1.0 ms on this PC and a restore about 1.2 ms. On a Light laptop that's about 2.5 times as much, inside a 33 ms frame, and a rollback at 120 ms ping can take a restore and several saves in one frame.

Simulation measured the three exact cuts together at **−42% a save and −56% a restore**, with every gameplay hash the same:
- **Cut 1 (Simulation's):** the style tracker's six counter arrays become packed arrays, plus an `"owned"` entry in `Fighter`'s `SNAPSHOT` rule.
- **Cuts 2 and 3:** Netcode's, below.

## Cut 2: a fighter's owned sub-objects copied in place

**Today.** The generated copier (`NetSnapshot.generatedSource`) sends every object field through `Copier.value()`, which does three things:
- looks the object up in the identity map, so a shared object stays shared;
- takes a pooled object of its class, or makes one;
- dispatches to the class's copy function through the chain of `is` tests.

That costs about 3 µs an object whatever its size, and a fighter has about ten small sub-objects.

**The cut.** For a field named in its class's `SNAPSHOT` `"owned"` rule (field → class), the generator writes a direct copy:

```
if s.act == null:
    d.act = null
else:
    if d.act == null or d.act.get_script() != <class>:
        d.act = <class>.new()
    _c<n>(s.act, d.act, m)     # that class's typed copy, called straight
```

- No identity map, no pool, no dispatch. The destination's own sub-object is reused: a pooled fighter copy keeps its children, so a steady-state save allocates nothing.
- The fields are Simulation's list: `act`, `input`, `style`, `kik`, `hd`, `jug`, `wel`, `brk`, `fle`, `form`, `flt`, `ai`, `lastSeen`. The generator only reads the rule. A class with no rule copies as today.
- **The rule's promise:** an owned object is reached from exactly one place in the whole state, its fighter's field. If anything else held it, the identity map would no longer keep the two together, and a copy would split one object into two. That's a silent desync. So the promise needs the guard below.
- **The class is checked exactly** (`get_script() ==`, not `is`). A subclass copied by its parent's function would lose fields, so the guard refuses a subclass too.
- **The reflective copier** (`reflectOnly`, the fallback when the generated script doesn't compile) gets the same branch, so the two stay one behaviour.

## Cut 3: restore writes into the live objects

**Today.** `restore` disposes the live state's objects, then fills new or pooled objects from the copy. The pool runs dry after a few rollbacks, so the next saves allocate (a new fighter alone costs 16 to 26 µs). And every object the host holds a reference to is replaced.

**The cut.**
- **At take:** each snapshot keeps `rev`, mapping each copy object to the live object it came from. It's already in hand as the inverse of the copier's map, at about 130 entries a snapshot.
- **At restore:** `value()` writes each copy object back into `rev[copy]`, its live original. Every field is written, so the object's state is exactly the copy's.
  - Objects made after the save drop out, as today.
  - Objects removed since the save are still held by `rev`, so they come back.
- `SimCore.dispose(S, true)` stays first. It breaks the cycles of the objects that drop out, and the kept ones are then refilled in full.
- **What the host gains:** a rollback allocates no objects and takes nothing from the pool, so the saves keep theirs. A host's reference to a fighter or a building stays good across a rollback. Today it must read them from S again; that stays allowed.
- **Memory:** a snapshot's `rev` keeps the objects removed since the save alive until the snapshot is dropped. That's at most the session's lead, 8 to 20 ticks.
- **Cut 2 inside cut 3:** a live fighter's owned children are refilled in place too, through cut 2's branch.

## The lasting guard: `NetSnapshot.aliasAudit`

`rollback_check` runs `aliasAudit` on every setup it plays (each straight run's start, middle and end), so a rule added there is checked in CI everywhere with no new CI line. Two new rules:

1. **Each owned object is reached once.**
   - The audit records every object reached through an owned field, and counts every path that reaches it: object fields, arrays and dictionaries, the whole state.
   - A count above one is a finding: `owned S.fighters[3].act also at S.dirS.ex.attackerAct`.
2. **Each owned object is of its rule's class exactly.** A subclass, or another class, is a finding.

Netcode keeps `aliasAudit`'s output as it is: a list of findings, empty when clean. The existing rule (no plain container reached twice) stays.

## Checks

- **Equivalence: the new copier against the reflective one.** For a duel, a Pile-On with the six NP rows on (13 bodies) and two fights, at ticks 0, 300 and 900:
  - take with the new copier and with `reflectOnly`, and compare the two copies field by field (`NetDesync.firstDiffs`);
  - restore each into the live state in turn and compare again;
  - step 120 ticks after each and compare the gameplay hash with a straight run.

  It goes in `rollback_check` as a row, so it needs no new script.
- **Negative controls.** Each must be caught; `rollback_check`'s `--negative-control` gains them:
  - **"owned alias":** a second fighter's field set to fighter 0's `act` before the audit → `aliasAudit` reports it;
  - **"owned subclass":** an owned field given a subclass → reported;
  - **"skip a field":** the generated owned branch leaves one field of `act` uncopied → the equivalence row and the hash rows fail;
  - **"in-place miss":** restore leaves one field of a reused live object unwritten → caught.
- **Gates:**
  - `rollback_check` on every CI setup;
  - `desync_check`, `fork_check` (Simulation's, which uses `NetSnapshot`), `two_pc_check --self-test`;
  - `lan_check`, `lan_cards`, `moments_check`, `transport_check`;
  - Simulation's `parity.gd`: the hash may not move;
  - the data job;
  - the web parity workflow, because the generated copier is compiled at run time in the browser too.
- **Timing:** `snap_probe` and `restore_profile` (Netcode's scratch probes) and `net/tools/rollback_bench.gd`, in a quiet window or as the floor of many samples, at 9 and 13 bodies.
  - Targets, from Simulation's quiet run: save about −42%, restore about −56%.
  - Also Simulation's note: a save right after a restore was about 0.3 ms slower, probably the cache. With cut 3 a restore touches only the live objects, so measure whether that gap closes.

## Order and size

1. **Orb's LAN co-op batch lands.**
2. **Simulation parks cut 1** (the packed counters and the `"owned"` rule) with its full gates. The rule changes nothing until Netcode's generator reads it.
3. **Netcode parks cuts 2 and 3** in `net/snapshot.gd`, with the guard and the rows. All Netcode-owned, no grant.
   - Cut 2 can land a little after cut 1. Cut 3 needs nothing from Simulation.
   - Size: about two sittings, one for the build and one for the gates, the controls and a quiet-window timing.

## Risks

- **An owned object shared somewhere later** (a director holding a fighter's `act`) would split on a copy. The guard catches it in every `rollback_check` setup in CI, but not in a match no setup plays. The owned list should stay short, and a new owned field should come with its audit.
- **In-place restore keeps removed objects alive** for a snapshot's life, which is small. It also changes when host-held references go stale (they no longer do). Rendering and UI read S again after a rollback today, so nothing relies on the old behaviour.
- **The generated copier's text grows.** It's still compiled once a run; the web build compiles it too, which the web parity workflow checks.
