# Park: thread step 2a, the noise memo can be a planet's own (World, 2026-12-21)

World's park, no grants. `git apply --check` clean on main fb6bcd39d. Plan: docs/world/thread-step-grants.md (step 2: isolation of stage A).

**What it does.** A planet's noise reads (`_vn`, `_fbm`: the lattice memo and the octaves-left-out switch) can now go through a memo object the planet owns (`Planet.nm`, a `WorldPlanet.NoiseMemo`) instead of the statics `_vcSlot/_vcKey/_vcVal/_octOff`. `Planet.nm` is null by default, so every planet on the main thread reads exactly as before, through the statics. A build on a worker thread (step 3) sets `nm` on its planet and writes no static. `_fbm` and `_vn` take the memo as their first argument; the 40 call sites in planet, climate, land, field and plateb pass `P.nm` (the plate-B make's context carries it).

**Nothing changes yet:** no code sets `nm`. This is the plumbing plus its proof.

**Proof** (a scratch clone, one lane, below normal priority):
- Bit for bit: `planet_digest` (8 lines: gens 1 and 2, rivers, plates B, two seeds) identical to unchanged main; `dig_probe` (10 setups, small to Big, gen 3, lakes) identical; parity golden passed; farmap_check, field_check, pure_check 0 failed.
- `noise_check` (+3 rows): a memo object gives the statics' bits (6,000-step walk over five seeds with octaves left out); reads through it leave the statics' slots alone (933 before and after); control: a memo with a wrong corner is seen (300 of 300 differ).
- Speed: the main path is the original code behind a null test: 200,000 `_fbm` calls took 338 and 353 ms against 343 and 345 ms on main (a version that always went through the object cost 52% more, so it was dropped).

**Still to do for step 2** (the audit's write set of stage A, about 30 statics): WorldLand's last-point scratch (`_zP _zx _zy _zz _zR2 _cand _dk`, `_rA _rB _eEdge _eConv`, 37 reads, every function has `P`) moves onto the planet; WorldClimate's `_cT/_cM` result slots; the private memos `_planets`, `_slices`, `WorldField._fields`, `WorldPlan._memo`, `WorldWaterRec._twinMemo` with a merge at install; priming of the data modules; the cache write as its own task. Then `planet_thread_check` with its worker rows.
