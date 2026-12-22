# big-job: what each job holds, and jobs over 3 GB say so (Tools, 2026-12-22)

Patch: `big-job.patch` (sha1 c47d1cd6). Applies on 5696ab602. `tools/machine/turnstile.mjs` and its self-test, `tools/godot-run.sh`, `docs/tools/turnstile.md`.

## What changes

- `--status` shows each running job's committed memory (the job and everything it started). When the floor holds the line it names the job that holds the most, and the total of all running jobs: a small total means the memory is elsewhere.
- `--memory <GB>` (or `ORB_RUN_MEMORY`): a run over 3 GB says so, and does not start while **another** session is named to go first. The named session's own big run starts (my reading of the rule; the literal one would block the named session's work).
- A job past 3 GB that did not say so is marked in `--status` and written once to `~/.orb-turnstile/big-jobs.log`, by `--status` or by the first in line (every 30 s). With nobody waiting or asking, nothing looks. Nothing is stopped.

## Limits

Older clones do not know `--memory`: their launcher hands the word to the engine. Jobs already running or waiting are untouched.

## Checked

Turnstile self-test 85 of 85, launcher guard 50 of 50. With the stand-aside and the watcher switched off, three rows fail. The new `--status` on a copy of the live line read real process sizes.
