# memory-line: short of memory, the line's order decides (Tools, 2026-12-22)

Patch: `memory-line.patch` (sha1 e31c869c). Applies on 053ed9871. `tools/machine/turnstile.mjs`, its self-test, `docs/tools/turnstile.md`.

## The fault

With places free, `plan()` gave every waiting job one, and each then checked memory by itself: whoever looked when 4 GB came free got in, whatever their place in the line.

## The rule now

- The next free memory is for the first in line (named session, then gates, as before). Each one behind starts only if there is 1 GB for everyone ahead of it as well, so plentiful memory slows nothing.
- **A head that can never fit:** there is none, as every job is counted alike. A head that dies leaves at the next look. One alive but not looking for 30 s is passed over. With nothing running, the first in line starts whatever the memory.

## Swapping it in

Only the `.mjs` changes; `godot-run.sh` is untouched. Jobs already waiting run the old code they loaded and finish their wait by it: **until they have started, one of them can still take memory out of turn.** New waiters count them as ahead. The ticket gains one field, `seen`, which the old code ignores. Land by git.

## Checked

Self-test 55 of 55: real waiting processes with a free-memory figure changed under them (named session first though last, gate before an earlier short job, a dead head, a deaf head). With the order switched off, the first two of those fail.
