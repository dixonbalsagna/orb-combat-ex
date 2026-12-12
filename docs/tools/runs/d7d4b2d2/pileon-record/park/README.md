# pileon-record: the Pile-On clips and the record, and Camera's scratch words (2026-12-12)

Patch `pileon-record.patch` (sha1 `7e927beb89379e7477bc40286411f9ec0d3709a5`), cut on `d7d4b2d20` **with `capture-words` and Rendering's `pileon-clip-8` applied first** (it also applies without clip-8). Node tools and one doc section; no game file, no data, no CI line (the self-tests it changes already run in CI).

```
git apply docs/tools/pending/capture-words/capture-words.patch
```

```
git apply docs/tools/pending/pileon-record/pileon-record.patch
```

## The rule (tools/flash/pileon-build.mjs), as the EP and QA set it

1. **Does the build carry Pile-On?** Only whether it can be reached, read from the build's own pack: `data/fight/horde.json` `enabled`.
2. **If it does**, every clip of `pileonClips` is required, read on that build. One of the five switches they need off: **refused**. Only a build without Pile-On gets `not read: needs Orb's full state`, and those lines count in no total. A switch that cannot be read is refused too. A build from before Pile-On (the game's code, none of Pile-On's, no switch file, like the site's pin of 2026-10-19) cannot reach it.

`run-pixels.mjs` applies the same rule before capturing. `release-pass.mjs` applies it in `--record` and `--verify`, on every build named with `--build`; with none, on the commit's data, and a carrying commit must name its build. The record lists what it `covers` and what was `notRead`. `build-site.mjs` already passes the site it publishes; `interim-run.sh` now passes its export.

**"Read on that build"** is a fingerprint of the game data inside the pack, not the pack's bytes: two exports of one commit differ in bytes (commit label, import ids), so a byte match would refuse every site built by CI from a record made here.

## Scratch words

`run-pixels.mjs --scratch-word size` takes a trial word off the list for one run. Each row is marked and the record refuses the run.

## Checks

Node only, in a scratch copy. release-pass self-test 162, run-pixels, held-camera 60 of 60 (with clip-8 in), the site-interim self-test (255) and the other flash self-tests pass; check-scripts-table, record-paths, content screen, godot-launch and workflow-path checks pass. Three planted breaks each fail the new rows (a switch off counted as no Pile-On; no check of where clips were read; nothing ever "not read"). The pack reading was tried on three real builds in scratch: a plain web export (no Pile-On), and two desktop programs in Orb's state (carries it, nothing off).

**Not done:** no browser ran, so no real capture has gone through the new path.

## Limits

- **A desktop program cannot be matched to a web capture if their data differ.** Captures run on a web export. A program whose data is not the same as the export read is refused.
- **An owner-approved interim prints a record's problems and builds anyway** (Orb, 2026-10-18). This rule is one of those problems there. Making it stop the build would change that order.
