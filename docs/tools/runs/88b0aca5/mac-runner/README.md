# mac-runner: ask for another Apple silicon machine (Tools, 2026-12-22)

Patch: `mac-runner.patch` (sha1 14117f34). Applies on b8dc421f9. One file, `.github/workflows/mac-check.yml`, run by hand only.

## Why the Mac job never ran

Runs 50994045287 and 51008579973: the x86 job passed, the Mac job was cancelled after about 25 minutes with no steps. GitHub's own note on it: "The job was not acquired by Runner of type hosted even after multiple attempts. Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."

So no free `macos-15` machine was found. It is not our job's time limit (that starts when a machine takes the job), and there is no setting that makes GitHub wait longer.

## The change

The job asks for `macos-26` (GitHub's current default Mac label) unless the run chooses `macos-15`. **Whether `macos-26` has more machines free is not known**: it is a second queue to try, at no cost.

## Without this patch

Re-run only the Mac job of a failed run (`gh run rerun <id> --failed`), which keeps the x86 job's numbers, at another hour.

## Checked

`check-workflows`, `check-workflow-shell`, `check-workflow-paths` pass. Not run on a runner.
