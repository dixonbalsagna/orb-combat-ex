# Candidate rehearsal on d493a7f1 (window 6)

Tools, 2026-12-06 (EP alpha brief, job 1). A dry run: nothing published, no tester sees it. Candidate commit **d493a7f1** (window 6, golden target 2d3a2e23, CI green). Main has moved on by docs commits and `qa/` files only, so the game's files are the same. The gates are Legal's table (`docs/legal/outside-tester-gates.md`; the record layout is `docs/legal/runs/next-candidate/README.md`). G23 and the G4-L lines are in Legal's table too, so they are listed.

## Result

| State | Gates |
| :--- | :--- |
| **Pass** | G1, G5, G11, G12, G17, G18, G19 |
| **Fail** | G4 (named owners below) |
| **Blocked, needs Orb** | G8, G9, G14, G15, G16, G22 (names list) |
| **Blocked, needs a person on a Linux machine** | G23 |
| **Blocked on another owner's step** | G2 (EP), G3, G6, G7, G10 (testers' package: waits on G8, G9, G15), G13 (the played match exists, in a run artifact expiring 2026-12-07 13:17 UTC; the scan waits on a yes to download it), G20 (Accessibility), G21 (waits on a passing G4 and a counted desktop reading) |

Every gate that waited only on the candidate's own record: **G1, G11, G12 pass; G2, G20 have a named owner; G3, G6, G7, G10 cannot be taken until Orb's yes (G8), the testers' words (G9) and the report channel (G15) exist; G22's names-list run needs Orb's list on this PC.**

## Gate by gate

| Gate | State | Record and reason | Owner of the next step |
| :--- | :--- | :--- | :--- |
| G1 CI green | **pass** | `CI` run 47594676758: 36 jobs, 36 success. Same commit: `Content screen` 47594676764, `Workflow lint` 47594676755, `Web parity` 47594676753, all success. Not CI: the flash nightly is red on main (a baseline matter, see G4 and `docs/tools/pending/collapse-normal/`). `desktop-builds.yml` (dispatched by the EP on d493a7f1, run 47639186719) **succeeded**, Windows runner job included: the three packages made and verified, the bench hash `b35bcd12702072f5` equal in the project, the exported Linux program and the exported Windows program (`ci-runs.txt`). | Tools |
| G2 EP's local gate | **blocked** | No `docs/ep/runs/` record for d493a7f1 (the window 6 gate is s478; its records are with VFX's and Simulation's run folders). | EP |
| G3 packed data matches the plan | **blocked** | The testers' package cannot be made: `testers-package-refusal.txt` (no committed `docs/ep/approvals/desktop-test-builds.txt`: G8). The same code as an owner-private build **was** made, Windows and Linux (`owner-private-build-record.txt`): embedded pack read, bench hash `b35bcd12702072f5` at tick 2400 equal in the project and the Windows program, no step failed. That shows the build works; it is not G3's record. The CI run 47639186719 read the same hash on the runner's Linux and Windows programs too (`ci-runs.txt`); also not G3's record, which is the testers' package. | EP (G8), then Tools re-takes it |
| G4 flash, locked Reduce flashing, 42 clips | **fail** | On d493a7f1 (nightly page words, both sizes, four readings a clip), **26 of 42 read so far: 12 pass, 14 over**; the rest still reading. Collapse over the line on this tree and on 59ddae54 (3 / 4 / 4 reduced; `docs/tools/pending/collapse-normal/README.md`). No pattern read (RL-328). The per-clip table of stretches (ticks, what is on screen) comes with the read's own report. Needs a passing reading. | Camera (the follow motion), Rendering (the contrast), VFX (blast rings, clash blooms): see `docs/tools/g4-plan.md` |
| G4-L locked, checked by hand | **blocked** | Only needed when G4 is read in the locked mode alone (it is). The three lines are for Legal with Tools or QA on a built testers' package. | Legal; Tools or QA |
| G5 flash measuring chain | **pass** | Run 2026-12-06: `tools/flash/selftest.js` 101 checks, `split-merge-selftest.mjs` 17, `release-pass-selftest.mjs` 133, all pass. | Tools |
| G6 notice before play | **blocked** | A testers' package is refused (G8). In code on the owner-private build of the candidate: the routes check passes (lock true, capture hook false, the six bypass words are the reviewed ones). | EP (G8), Tools |
| G7 Reduce flashing locked | **blocked** | As G6. The built owner-private program reads `lock_reduce_flashing true`, `capture_hook false`, `testers_package false`, on Windows and Linux. | EP (G8), Tools |
| G8 Orb's recorded yes | **blocked, needs Orb** | `docs/ep/approvals/` does not exist. | Orb, EP |
| G9 README and NOTICES words | **blocked, needs Orb** | `tools/site-tester.json` is still `draft: true` (Orb has not read the words); a testers' package refuses while it is. | Orb |
| G10 nothing leaves unsent | **blocked** | As G6. The owner-private record's routes check found no `net/` code and no public feedback target. | EP (G8), Tools |
| G11 bystanders never die | **pass** | The CI world job: `World checks` shards 1 to 5 of 5, all success in run 47594676758 (the bystanders check is among them, as Legal's row records). | Tools |
| G12 public repository screen | **pass** | CI `Content screen` run 47594676764 success on d493a7f1; a local screen today read 14,768 text files, 0 failing hits. | Tools |
| G13 report holds no name or path | **blocked** | The scan and the report maker are built and pass their self-tests today (12 and 22 checks). No played match from the candidate exists to scan: the only real match file is from 3c783a0f. A played match from d493a7f1 now exists: the Linux counted-one run 47639189021 (success) saved one, 23380 ticks, all five moments seen, in its run artifact (46 KB, one day, expires 2026-12-07 13:17 UTC; `ci-runs.txt`). The report scan has not been taken on it: downloading the artifact needs a yes. | EP (a yes to the download), then Tools |
| G14 paperwork signed off | **blocked, needs Orb** | Legal's rows, and Orb's read of the testers' words; the deletion promise is unanswered. | Legal, Orb |
| G15 report channel | **blocked, needs Orb** | `.private/testers/report-channel.txt` is empty on this PC; no report server. | Orb, Legal |
| G16 testers told and acknowledged | **blocked, needs Orb** | Orb's private list, never in the repository. | Orb |
| G17 licence line | **pass** | `docs/ep/vision.md` records "all rights reserved through Alpha with a permission page, public code decided at Beta"; the in-game line (`ui/data/howto.json`) says "all rights are reserved during the Alpha". | EP |
| G18 title on the page | **pass** | Excused in writing by RL-261 (restricted, unlisted, unpromoted, "working title"). The paid search comes before any public page. | Legal |
| G19 LAN | **pass (not applicable)** | Orb's decision 13: LAN is for Orb and Orb 2 only; the outside package has none. | Legal |
| G20 accessibility baseline | **blocked** | The latest record is `docs/accessibility/runs/30f9c097/`, not d493a7f1. | **Accessibility** (re-mark on d493a7f1) |
| G21 flash on the desktop files | **blocked** | Needs a passing G4 reading first, then a reading of the desktop package (the capture is a record only). Neither is a passing record on d493a7f1. The Linux counted-one run (47639189021) did read the desktop program's own frames, one whole match, reduced, 1280x800 on an online software-GL machine (RL-299, not a counted reading): general 4, red 0, area-15% 5, 2 s memory 5, FAIL, ten stretches over the gate (`ci-runs.txt`). That is a method proof and agrees with G4. | Camera, Rendering, VFX (G4), then Tools |
| G22 no tester file or name | **blocked, needs Orb** | The screen part passes (G12). The run with the names list needs `.private/testers/names.txt`, which does not exist on this PC. | Orb |
| G23 Linux program started by a person | **blocked, needs a person** | The Linux package of d493a7f1 was built and verified here (magic bytes, pack, notices, lock, executable bit); it was not played (Windows host). | Orb or a trusted Linux tester |

## What was built, for the next run

`owner-private-build-record.txt`: Windows zip 45,056,329 bytes (sha256 `ebd1f8d0...e656cd49c`), Linux tar.gz 36,030,559 bytes (sha256 `fcf67206...401101c79`); neither was kept. Version 0.1.2. The bench hash is `b35bcd12702072f5` (the earlier build 4d920283 read `62c655e5401c8036`: windows 5 and 6 moved the golden). `window-check.txt`: the ten nightly windows still hold their event on d493a7f1.

## Surprises (nothing in the real candidate should be new after this)

- The testers' package is refused at the very first step by the missing approval file, so the rest of its refusals (draft words, empty channel line) cannot be seen until Orb's yes exists. Expect them in that order: G8, then G9, then G15.
- The nightly flash is red on main for a reason that is not G4's: the collapse record is stale (README in `docs/tools/pending/collapse-normal/`).
- The G4 reading is long: about 10 to 25 minutes a clip, about 11 hours for the 42, and is still running.
- Both CI runs the EP dispatched on d493a7f1 passed (2026-12-06; `ci-runs.txt`). The bench hash `b35bcd12702072f5` is the same in four places: the project, the exported Linux program and the exported Windows program on the runners, and the owner-private build on this PC. Windows started and stayed up 30 seconds on a Windows runner. The Linux whole-match reading fails the flash gate (4 / 0 / 5 / 5, method proof only).
- The artifact of the Linux reading holds the only played match from this commit and expires 2026-12-07 13:17 UTC; the G13 scan waits on a yes to download it.

## Next, for the real candidate

1. Orb: G8 (yes to builds), G9 (read the testers' words), G15 (report channel), the names list for G22, G16 and G14.
2. EP: dispatch `desktop-builds.yml` and `linux-reading.yml` on the candidate (G1 record, G13 and G21 inputs); the gate record for G2.
3. Accessibility: re-mark on the candidate (G20).
4. Camera, Rendering, VFX: G4's over clips (the G4 table when the read finishes).
5. Tools, after 1 to 3: the testers' package, its `routes` and `verify` record (G3, G6, G7, G9, G10), the report scan of a played match (G13), the names-list run (G22).
