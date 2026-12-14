# report-log: GB-027, a saved report has no copy of the game's log

`report-log.patch`, sha1 `0a27cfd3f844`. UI files only, no grant, no help needed from Tools. Independent of `play-again-two`.

## Cause and fix

A built program keeps printed lines in memory until something goes to the error stream. In a run with no errors the log on disk is empty at the moment of saving, so nothing is copied. `UiReportLogs.copy_into` now writes one line to the error stream first whenever it copies the live log folder. That covers F9, "Save this match", the feedback save and the report zip.

## Checked in a built program

Two Windows release exports of the same commit, run headless with their data moved aside, each with a scratch autoload that prints a line and then saves the logs as a report save does (`runs/logprobe.gd.txt`; `runs/built-program.txt`):

| Release program | Log on disk before | Copied | Copy holds the line |
| :--- | ---: | :--- | :--- |
| Without the patch | 0 characters | nothing | no |
| With it | 0 characters | `log-this-run.log` | yes |

The report rows of `hud_check`: 52 of 52 (`runs/report-rows.txt`).

## Not covered

- **No check in CI can catch this.** A debug build writes every print at once, so it takes a built program. QA's smoke test is the check.
- A run that crashes or is killed still loses the lines it had not flushed. Turning on `application/run/flush_stdout_on_print` for release would keep them, at the cost of a disk flush on every print; that is a project setting (Tools), not done here.
- F9 itself was not pressed in the built program; the probe calls what the save calls.
