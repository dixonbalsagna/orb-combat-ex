# A flash reading of one window of a saved match

Owner: Tools. 2026-12-01. For comparing a change (a Camera lever) on the very moment a saved match read over the line. **Not a gate, not a release record, and not the desktop's picture:** it reads the web build, drawn by this PC's graphics card; compare its readings with each other only.

```
node tools/flash/match-flash-read.mjs --file <match.json> --from 8440 --to 8640 --out <new folder> [--patch <lever.patch>]
```

Run it as that one line, straight from PowerShell or a shell: it puts itself and what it starts below normal priority, so no wrapper is needed. A copy of the tool outside the project asks for `--repo <the project's folder>`.

- `match.json`: a saved match ("Save this match", a LAN save, or the "match record:" line of a `linux-reading.yml` log: `gh run view <run> --log | grep -m1 'match record: ' | sed 's/.*match record: //' > match.json`).
- `--rev <commit>`: the build to play it in; by default the commit the match names. Another commit replays it only if the sim and the data are unchanged.
- `--patch`: the lever, applied to a scratch copy of that commit. **Render-side only**: a change to the sim or its data makes another match, and the run says so and stops.
- `--lead 150`: ticks captured before `--from` (the analyser counts nothing in its first 60 frames, 120 for the two-second reading).
- `--sizes`, `--normal` (Reduce flashing off; it is on by default), `--words` (page words), `--prepare-only` (build and check, no browser), `--build <folder>` (capture again from a folder already built).

## What it does

1. Exports the commit into `<out>/tree`, applies the patch, puts a playback into that copy's capture hook (`tools/flash/record-hook.mjs`; the repository's hook is not touched) and exports the web build.
2. Headless: the file must replay there to its own final state; the sim's state at `--to` is taken (`tools/flash/record_check.gd`).
3. Captures every tick at each size through the guarded launcher, one at a time. The page's state at `--to` must equal step 2's, or the run fails: it would be a capture of another match.
4. Reads the frames at both scales and writes `<out>/reading.txt`: the four readings and the worst.

The web page is not played to the match's end: the headless replay proves the end, and equal state at `--to` proves the page played the same match that far.

A capture needs the PC's capture slot like any other. Check: `node tools/flash/match-flash-read-selftest.mjs`.
