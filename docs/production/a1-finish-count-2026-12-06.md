# A1's finish count, 6 December 2026

Production Operations, for the Executive Producer. A recommendation: nothing here is decided. It re-counts A1's finish line against the ten exit lines in `tools/milestone-data.mjs` and the register's A1 rows in milestone-rows.md (as of 4 December, with the A2 sprint page for later landings). I did not open the underlying records again, so a line is marked only as far as its register row or a page it names says.

**The 25 November count (16 of 44 parts, 21 once the medium planet landed) can't be repeated part for part: the 44 were never saved as a list, only as job counts (A2-sprint.md, section 1).** This count is by the ten exit lines, a coarser grain, so the two are not comparable.

## The ten exit lines

| # | Exit line | State | Evidence, and what is left |
| ---: | --- | --- | --- |
| 1 | X-29: one command and CI make the Windows and Linux builds; version number; changelog | met, by the register | A-TOOLS-01 reported (CI run 43589936940; local build db4f85a2); `tools/version.json` reads 0.1.2. A-TOOLS-07's row still says briefed, so the tracker lags; the version on screen is part of Orb's one click |
| 2 | X-33: change control and ideas log exist; one backlog; working tree committed or ignored | **open** | change-control.md and ideas-log.md exist; the backlog is a draft (A-PROCESS-02 reported); A-PROCESS-03 is still briefed: the working tree holds 37 modified files and over 7,800 untracked ones, mostly record folders under docs |
| 3 | X-27: a replay carries its build id and a replay from another build is refused | met, by the register | A-SAVES-01's replay-verify reading is reported; the A2 sprint re-reads X-27 on the candidate |
| 4 | Golden record for the game as played, gates run as shipped | met | GW1a, GW1b and GW1c are on main; the later window goldens followed (latest 2d3a2e23) |
| 5 | X-17: beams started by other inputs, counted | met (first reading) | A-COMBAT-08 reported; Encounter's check is on main; the computer's beams are still about two thirds RT + B (A-AI-07), a fault the line expects |
| 6 | X-05: the mode smoke suite has run | met | the mode smoke is on a runner for Linux (b5fe5895) and Windows (docs/tools/mode-smoke.md) |
| 7 | X-23, X-26, X-06: frame record, loading times, scripted win rates | **partly** | win rates read on the played build (A-AI-04 reported; the Easy and Medium bands are not met on scripts); A-PERF-04 and A-PERF-06 (frame record and loading times on Orb's PC) still read not started in the register, though Performance has read frames since on other graphics hardware |
| 8 | Measuring tools for X-03, X-04, X-13, X-16, and the screen sweep | met (first readings) | A-COMBAT-08 reported; readings for X-13, X-16 and X-17 saved in docs/qa/readings; the move-coverage probe (A-CONTROLS-06) is parked and gated, not landed |
| 9 | Planet scope: five sizes, small, medium and big measured, feet within 8 units | **partly** | GW1c (medium) landed; feet fixed (2a0cbd78, 6440e907); the small-and-big window landed on 26 November; Orb's second click on small and big is not recorded |
| 10 | Spikes S1 to S5, one page each | **partly** | S1 (trial page), S4 (the move-table page 23f781b1) and a S3 dry run are on record; S2 has readings and a draft trial page; whether S3 and S5 have their closing lines is not confirmed from here |

**Count: 6 met (lines 1, 3, 4, 5, 6, 8), 3 partly (7, 9, 10), 1 open (2).** Of those six, lines 1 and 3 are met only by a register row whose evidence I did not reopen.

## Ruling (EP, 6 December, d47b8a2a)

**A1 is marked ended, and every open line is carried into A2 by name:** X-33 (the working tree; the EP's, after window 7); A-PERF-04 and A-PERF-06 (Performance); the closing lines for S2, S3 and S5 (their current owners); Orb's second click for small and big (Orb's list). Lines 1 and 3 stand as the register has them. What follows is the count's own reading, written before the ruling.

## What the count supports

**By itself it doesn't support marking A1 ended.** A1's goal is that main is the game Orb plays and the build exists, and that is true in substance. But three lines are partly done and one is open, and two of those are small: Orb's one click on a numbered build (version on screen, frame record, loading times, menu stills), and the Executive Producer's own housekeeping (adopting the backlog, the working tree).

## What would close it, smallest first

1. **The working tree** (line 2): commit or ignore the record folders under docs, and record the backlog's adoption. The Executive Producer's.
2. **The closing lines for S2, S3 and S5** (line 10): three one-page notes.
3. **A frame record and loading times on Orb's PC** (line 7): Performance, with Orb's quiet window.
4. **Orb's one click, and the second click for small and big** (lines 1, 7, 9), which fits the `orb-sitting.md` step list only if the Executive Producer hands over the build.

I'd mark A1's end when lines 2, 7, 9 and 10 each read met, or when the Executive Producer rules any of them carried forward by name, as the path allows (04-path-to-alpha.md, "If a milestone misses its exit").
