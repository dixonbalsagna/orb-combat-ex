# crash-box: a crash is loud to us, and the line waits when memory is short (Tools, 2026-12-21)

Patch: `crash-box.patch` (sha1 4d586912). Applies on a09ff0120. Docs are in the patch (`godot-launcher.md`, `turnstile.md`).

## The box of 21:33:05

- **The run is not identified.** No session log shows a crash then. Near that moment: Animation's `anim_check` started 21:32:46 and finished normally; Combat's gate runs were going; VFX stopped a window capture at 21:32:56, and it was gone from the process list at 21:33:02, before the box. The address is Windows' own raise call (KERNELBASE.dll), so it does not say which library was missing a function.
- **Why nobody saw it:** in Git Bash this crash reads as **exit 127**, which looks like "command not found".
- **The launcher and Node already start the engine with no-box set** (measured: Git Bash 0x0003, Node 0x8003, PowerShell alone 0x0001 or 0x8001; table in `godot-launcher.md`). Nothing needed setting. The patch pins it with a test.
- **So this is not closed.** Either the engine was started another way, or Windows shows this box in spite of the mode. I did not test the second, because a wrong guess puts another box on Orb's screen.
- **Evidence that the mode works for ordinary crashes:** Rendering's Forward+ captures ended in a segmentation fault (exit 139) at 21:41, 21:42 and 21:46, through the launcher, and Windows logged one box all evening, at 21:33.

## What the patch does

1. **A crash is said and named.** Exit 132 to 136, 138, 139, and 127 from an engine that is there, print `CRASH` with the run's name and session, and add a line to `<home>/.orb-turnstile/crashes.log`; `--status` shows the past day's. On a person's PC the launcher now stays as the engine's parent on the runs where the engine used to replace it. CI is unchanged.
2. **Memory floor: 4 GB of free committed memory** (`turnstile.json`). Below it a new job waits, unless none of ours is running. Window runs are not held.
3. **Two self-test faults met on the way:** the launcher guard's test queued in the PC's real line (it failed tonight with the line full), and one turnstile order check could lose a race on a loaded PC.

## Why 4 and not 6

A headless job held about 0.6 GB; with ten running, 2.7 to 3.9 GB was free of 46. A floor of 6 would have held about half of them. **With the figures of 22:00 tonight, landing this will hold new jobs at once** until some end.

## Run (stand-ins only; no Godot started)

- `turnstile-selftest` 48 of 48. On the old launcher and the new turnstile, 7 of them fail.
- `godot-run-guard-selftest` 48 of 48.
- `ci-local --jobs data` 46 of 46; content screen 0 failing hits.
- `window-guard --self-test` **44 of 47, with and without this patch**: the three whole-run checks hit their 40 s limit on the loaded PC. The same run by hand passed, in 29 s.

## Not done

- No real crash was raised: the test reads the mode, and fakes a crash by exit code.
- Not in CI: the mode check needs Windows, and `turnstile-selftest` runs on the PC.
- A KILL of the launcher alone now leaves a scene run's engine running, as it already did for `--script` runs.
