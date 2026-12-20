# hash-trace: the same matches on two machines (Simulation, 2026-12-20)

EP's brief of 20 December, after Simulation's Mac read. The golden vectors and parity prove the core on Apple silicon. This trace covers the rest: the director, the world, Pile-On, a 2v2 and Orb's trial switches. It plays fixed matches and prints the gameplay hash every 60 ticks. Tools' mac-check workflow runs it on Linux x64 and on Apple silicon, in both states, and diffs the lines: the first line that differs names the match and the tick where the two machines part.

Cut on 2a1741938. Record: `docs/sim/runs/2a1741938/hash-trace/gates.txt`.

## The patch

| Patch | sha1 | Files | Whose |
| :--- | :--- | :--- | :--- |
| `hash-trace.patch` | cbf7de9a | `sim/core/tools/hash_trace.gd`, new | Simulation's |

It applies with `git apply`; 0 CR bytes. It isn't a check script by its name (`tools/check-scripts-table.mjs` counts `*_check.gd` and `*_test.gd`), so it needs no CI row of its own. Tools runs it in `mac-check.yml`.

## For Tools: running it

```
"$GODOT" --headless --path . --script res://sim/core/tools/hash_trace.gd -- [--ticks=3600] [--every=60] [--cases=duel,lan,vs2,pile,trial] [--out=<file>]
```

**The matches.** Computer fighters only: no input, no clock, nothing read from the machine.
- `duel`: a 1v1 on the default (field) world, with the data's own switches.
- `lan`: the LAN duel as Orb's folder plays it (`NetLan.SETUP`).
- `vs2`: a 2v2 as the LAN plays it, with hits across on (`NetLan.SETUP2X`).
- `pile`: two-seat Pile-On on the default world, both seats played by the computer.
- `trial`: a duel with Orb's trial switches all on (`net/tools/trial.gd`). It always runs last, because it changes the loaded data for the rest of the process.
- A duel's setup names `"horde": false`, so in a state where Pile-On is the data's default the duels stay duels.

**The lines.**
- `TRACE-INFO`: the engine and the machine. It's left out of the digest, so it may differ.
- For each match, first `TRACE-CASE <case> data <the replay's data hash> setup <keys>`.
- Then `TRACE <case> <tick> <gameplay hash>` every `--every` ticks.
- At the end, `HASH TRACE: <cases> cases, <lines> lines, digest <hash of every TRACE and TRACE-CASE line>`.
- With `--out` the lines go to the file and only the last line is printed. Without it, all are printed.

**What to compare.**
- The digest is one value an x86 job can pass to the Mac job as an output, as the workflow passes the bench line today.
- On a difference, the Mac job prints its own lines, and the x86 lines (or the first line of each case, which fits in an output) show where the two part.
- Each `TRACE-CASE` line's data hash says first whether the two machines loaded the same data.

**Both states.** Run it once on main's data, then again after the state step (`tools/friend-state.mjs` in mac-check today, or `tools/orb-state.mjs`). Each state has its own digest.

**Time.** On Orb's PC, headless with other sessions running, 3,600 ticks of the five matches took 64 to 70 s. `--ticks=2400` would take about two thirds of that.

## Gates

- It ran on HEAD and on the lerp park, in main's data and in Orb's state: four runs, all exit 0, no script errors.
- 300 lines a run. HEAD and the park are the same line for line in each state.
- Digests on 2a1741938's data: main's data b2acff64e0a97334, Orb's state 72277caae35f1577.
