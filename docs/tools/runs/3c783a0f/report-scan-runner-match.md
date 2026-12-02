# The report scan on a real match's saved file (G13, X-21)

Owner: Tools. Run 2026-12-01 on this PC, with `tools/report-scan.mjs` as on main 3104c0f0.

## The file

The match saved by the Linux first-start reading (GitHub Actions run 46648525387, `linux-reading-runner.md`): the testers' Linux program of commit 3c783a0f played one match on an online build machine and saved it. 62,000 bytes, JSON (seed, inputs, final state). **It is a stand-in: no person played it and it is not a tester's file.** It is the match file only: no engine log of that run was kept.

## Results

| What was scanned | Result |
| :--- | :--- |
| the saved file as it came, with this PC's account and machine names | 1 file, 62,000 bytes, **0 findings** |
| the same, with the runner's account name (`runner`) added to the names | **0 findings** |
| control: a copy with a made-up Windows user path written into it | 2 findings (a user's folder; a drive path), exit 1 |
| the same match through `make-report.mjs` (parked, `docs/tools/pending/make-report/`), no game folder | one zip, 1 file, 12 KB; the scan inside it found nothing |

Within the limits (4 MB a file, 9 MB in all).

## What this does not show

- A played match's engine log: a windowed run's log holds graphics driver lines and more, and none has been scanned.
- A tester's own files, on their own computer.
