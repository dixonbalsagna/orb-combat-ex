# shot-check-storage: the shot-list check reads the replay rule (A-MARKET-07)

Owner: Tools. Parked 2026-12-01. Patch: `shot-check.patch` (apply from the repo root with `git apply`; made on main e98a0733). Reads `docs/marketing/pending/shot-replay-rule/README.md`.

## What changes

`tools/marketing/check-shot-list.mjs` and its self-test (now 33 checks; the CI line is unchanged):

- an archive entry with `storage: "local"` needs a full `source_commit`, a 64-character `sha256` and a size in `bytes`; nothing is read from git for it; any other `storage` word is a fault;
- `playable_now: false` needs `reason`, one of `intent`, `data`, `build`; `playable_now` and `matches_played`, when present, are true or false;
- a shot with `how.replay` and no `how.waits_for` needs `how.build` and `how.stand_in`, and the stand-in is a recipe shot of the list.

The real list and archive pass unchanged (15 shots, 1 entry, 0 faults).

## Tools' answer on the page: agreed, with these amendments

1. **"A replay shot needs a how.build and a how.stand_in or a waits_for"** is read as: with no `waits_for`, both `build` and `stand_in`. Please word it so.
2. **`reason`** is checked as exactly `intent`, `data` or `build`. The page also says the date; it names no field, so none is checked. Name it (`checked`, say) and Tools will require it.
3. **A local entry** also carries `source_commit` and `bytes`, as every entry does.
4. **Open point 1 (build id):** not quite "the commit plus its date" everywhere. `sim/core/replay.gd` takes the stamp's `id` when the stamp names one (the web page's: the commit and the build's cache key), else "commit date". So two desktop builds of one commit share an id; two web builds with different cache keys do not. The same id with different patched code is not refused (the code says so); different data is, by the data hash.
5. **Open point 2** (where kept build folders live): `homework/Files/builds` is git-ignored and nothing backs it up. Orb's call (F-MARKET-03); Tools has no store of its own.

## Not proven

- No archive entry of the new kinds exists yet, so the real files exercise none of the new rules; the self-test's made-up project does.
