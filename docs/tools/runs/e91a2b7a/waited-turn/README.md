# waited-turn: after 20 minutes, a job goes by arrival (Tools, 2026-12-22)

Patch: `waited-turn.patch` (sha1 39f52ea9). Applies on e91a2b7a1. `tools/machine/turnstile.mjs`, its self-test, `docs/tools/turnstile.md`.

## The rule

Named session first, as before. Then whoever has waited **20 minutes**, in order of arrival, whatever its class or its session's share (a gate that has waited that long too). Then gates, share, short, arrival. The memory floor is unchanged.

## Landing it

By git; only the `.mjs` changes. **Nothing running or waiting is thrown out. Jobs already waiting are not moved up:** they order the line by the old code they loaded, and promoting them would let two jobs each wait for the other. The rule applies to jobs queued after it lands. An older clone's jobs are not moved up either.

Older copies, today's included, still wait behind a new first in line: the figure shown to them now goes into both files they read, and the new code's own reading moves to `memory-real-2.json`.

## Checked

Self-test 66 of 66: both classes, arrival order, the share, the named session, an older ticket, and a real waiting job backdated 21 minutes. With the rule switched off, five of those rows fail. Today's copy from git, queued as a gate behind a new job that had waited 21 minutes: still waiting after 12 s; alone it got in.
