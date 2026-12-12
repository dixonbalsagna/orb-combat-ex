# pileon-grant (Tools, 2026-12-12): Rendering's Pile-On clips and held-camera retake, with Tools' changes

**This patch replaces `docs/rendering/pending/pileon-clips/pileon-tools-grant.patch` (`63b9c3c4`, was `d61c8777`).** It is Rendering's patch, with its changes after QA's read, plus the changes below. `pileon-hook.patch` is unchanged and lands with it.

`pileon-tools-grant.patch`: sha1 `a8d9990ffcc8`, 470 lines, 0 CRLF, cut on main `d2df50811`. It applies there after `pileon-hook.patch`, with `docs/tools/pending/flash-sources/` on top or not.

## The grant review

**Can a retake turn a failed clip into a pass?** The retake tool can't: it writes only into its own new folder, writes no `summary.json`, and exits non-zero whenever a clip failed. **Its page words could.** `run-pixels.mjs --path "...&scenery=1"` hides every body, effect and the interface, reads PASS, and writes a `summary.json` that `release-pass.mjs --record` accepts, because a record's rows carry no page words. `heldcam=`, and the older `nocam=1` and `nohud=1`, are the same kind. Fixed: **`run-pixels.mjs` refuses all four**, in `--path` or in a clip's own words, before anything is captured (exit 2).

**The refusal is in `run-pixels.mjs` only, not in `capture-web.mjs`.** The retake calls `capture-web.mjs` with `heldcam` and `scenery`, and the clip kit uses `nohud`. A self-test row holds this.

**Can the held-camera word reach a build a player gets?** No, twice over. The words are read only by the capture hook (`render/tools/flash_capture.gd`). The hook attaches only on the web with `flashcap`, on a build that is unlocked or has `capture_hook`, and `main.gd` `gate_args` drops `flashcap` on a public host name. It isn't on the desktop at all.

## Also changed

| What | Before | Now |
| :--- | :--- | :--- |
| A clip that failed on a sensitivity run alone (primary at or under 2.5) | routed to Camera | **"fails on sensitivity only: look by hand"**, with the held run's two sensitivity numbers. The held retake is still taken, so there is something to look at |
| A `--clip` with a typo, or a summary with no clip | "none of 0 clips failed", exit 0 | exit 2 |
| A clip `run-pixels` called NOT PASS because its count differs from the headless run | "none failed", exit 0 | says so, exit 1 |
| A clip read with `--skip`, `--variant` or `--ticks` | retaken as the whole clip: another stretch | NOT ROUTED, exit 2 (`capture-web.mjs` now writes `skip` into `clip.json`) |

The self-test runs in CI (`flash-selftests` job, a step after "Release-pass rules self-test"; seconds, no browser). QA's changes (`kindOf`, `heldOver`, `heldNote`) are read too: they change no verdict, exit code or page word.

## Checks run (scratch copy; Node only, no Godot)

With `pileon-hook.patch`, this patch and `flash-sources.patch` on `d2df50811`: `held-camera-selftest` 48 of 48; `selftest.js` 104; `nightly-ci-selftest` 56; `release-pass-selftest` 133; `run-pixels-selftest` passed; `nightly-selftest` 84; `split-merge-selftest` 17; `check-workflows` ok. **No frame has been captured**: the capture, the retake and the refusal in the hook are Rendering's run to prove.

**One thing that went wrong on the way.** To see the new rows fail, I broke the `nocam`/`nohud` refusal in a scratch copy. The row then let `run-pixels` go on to real captures, and **three capture browsers started** (10:40:37 to about 10:42:40, under the launcher's 40% CPU cap, no session name set). No frame was written. I stopped the run, checked that no process was left, and removed their folders and registry entries. The rows now pass `--clip no-such-clip`, so a broken refusal stops at "no clip matches" and no browser can start, in CI either. Re-checked broken that way: the three rows fail, no browser.

## Not in this patch

- **A full-set record still needs a second summary.** The seven Pile-On clips need an export in Orb's full state; every other clip is read on a plain one. A repeatable `--summary` in `release-pass.mjs` comes when Camera's two-player fix is in (the EP's yes).
- **Other page words can also change the picture** on a local build (`notiles`, `flat`, `nofill`, `nocover` and more, `main.gd` `URL_ARGS`), and `run-pixels.mjs` still takes them. A list of the words it does allow would close the whole kind. Not asked for, so not done.
