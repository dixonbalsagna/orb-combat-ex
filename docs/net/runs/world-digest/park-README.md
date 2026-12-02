# Park: world-digest, the two PCs compare the worlds they built (Netcode, 2026-12-01)

**One patch:** `world-digest.patch` (`d8636c3b1cad`), net/ and docs/net only. It applies on main fb11e17c. **PROTO 8 to 9.**

**Re-cut twice** since `6c74810035b9`:
- **Legal's condition:** the log line shows the other PC's parts as hex digits only. See below.
- **UI's answer:** there is no report row before a match, so the sentence now points to the report channel, in the EP's words.

## For UI and Legal: the testers' sentence

When the two PCs built different worlds, the LAN window's title reads:

> Couldn't start: the two PCs built different worlds. Close both games and try again. If it happens again, say so in the report channel.

- It is `NetHandshake.DIFFERENT_WORLDS`, after the kit's "Couldn't start: ", as the other refusals are.
- **Not on screen:** which part differs and both PCs' worlds. Those go only in the LAN log, as a line like `the worlds differ: the towns, 8292 buildings here and 8328 there; this PC's g … t … s … n 8292, the other's …`, with no address.
- **Reviews:** Legal had no concern with the words (2026-12-01).
  - UI said no report row exists before a match, so the first draft's "send a report from the menu" became "say so in the report channel". The testers' notes name Orb's private report channel.
  - The other two lines are as Legal saw them.

## Legal's condition: game numbers only in the log line

Legal has no concern with the words (2026-12-01), on one condition: the log line holds game numbers only, with no names, folder paths, machine names or addresses. Confirmed:

- **What the line holds.** `; the worlds differ: <part>; this PC's g <hex> t <hex> s <hex> n <count>, the other's g <hex> t <hex> s <hex> n <count>`.
  - The part is one of five fixed phrases: the ground; the towns, with two counts; the towns, laid another way; the match at its first tick; one PC sent no world.
  - The counts are integers (`int()`).
  - The digests are their first 12 hex digits.
- **The other PC's parts come from its packet,** so a changed game could put any text there. `NetWorld.line` shows anything that isn't hex digits as "?", which is the reason for the re-cut. A probe gave `g ? t ? s ? n 7` for a world whose parts were a PC's name, a folder path and a network address, with a count of 7.9 (`docs/net/runs/fb11e17c/world-digest/log-line-probe.txt`).
- **The rest of the log line is as before:** the time, and the title's words.

**Where the line can travel.** The LAN log exists only in the two-PC LAN kit (`--lan-log`), which is Orb's and Orb 2's folder, not the testers' package.
- Every desktop export preset (Windows, Linux, macOS) excludes `net/*`, and `tools/desktop-package.mjs` checks the package for it (RL-204, G19). So a tester's report never holds this line.
- In Orb's LAN folder, `tools/preview/lan-report.mjs` gathers `lan-log-*.txt` into the report's `logs` folder, and this line adds only the numbers above.

**The testers' words stay true.**
- `docs/legal/alpha-tester-note.md` ("The report folder holds your saved matches and copies of the game's own log files ... The game removes folder paths, your account name and your PC's name from those copies") holds as it is: the line adds none of those, and isn't in the testers' package.
- The same goes for the README's "What leaves your computer" in `docs/legal/tester-folder-notices.md`.
- `lan-report.mjs`'s own description of the logs ("ping, step counts, rollbacks, slow frames") is Tools' line. It could add "and, when the two PCs built different worlds, which part and their digests". That's Tools' call, and not needed for the notes.

## What it does

As proposed in `docs/net/world-digest-proposal.md`, which the patch marks as built.
- **`NetWorld.digest(S)`** (`net/world.gd`, new) is taken once by `NetHost`, on the match as built, before its first tick. It has four parts:
  - **g, the ground:** base heights, water and field records;
  - **t, the towns:** every building's laid record (place, size, kind, district) and planet point, and every tree;
  - **s, the match:** `SimHash` at tick 0;
  - **n, the building count.**
- **The hello carries it** (`NetHandshake.world`), and two different worlds fail the handshake on both PCs.
  - `failed` is the sentence above, and `worldDiff` names the part: the ground; the towns, with the counts; the towns, laid another way; or the match at its first tick.
  - A PC that refuses sends its hello once, so the other PC refuses too, even if it had none yet.
- **The loopback checks** send no world, and two hellos without one aren't compared.
- **One change from the paper: the towns part.** `SimHash` leaves out a far building nothing has touched (its plan is in the match key). A far town laid another way, with the same count, passes the state part. lan_check proves it: a far building moved left `SimHash` unchanged, and only the towns part caught it.

## Results

On main e90c513c plus the patch. The record is `docs/net/runs/e90c513c/world-digest/`. There are no SCRIPT ERROR lines.

| Row | Result |
|---|---|
| `lan_check` | **LAN: 0 check(s) failed**. The ground, a moved far building, a building fewer and the match are each refused on both PCs, naming the part; a clean pair starts with all four parts |
| `lan_check --negative-control` | **LAN: 0 check(s) failed**, with the new control: with the worlds not compared (`NetHandshake.worldBlind`), the pair on different ground starts |
| `transport_check`, and with `--negative-control` | PASS; 4 of 4 caught |
| `desync_check --seeds=1 --ticks=600 --profiles=lan,p120` | PASS: 18 runs, 0 failures |
| `enet_check` | not run here (CI only); its two processes now send and compare their worlds over a real link |

## Cost

- **In a match:** `NetWorld.digest` takes 18 ms at Small, 49 at Medium and 93 at Big (planet 7, a busy PC), once a match, against builds of 4 to 13 s. Nothing a tick. The hello grows by about 130 bytes, sent until both agree, as now.
- **In CI:** lan_check (net-3, "Network checks 4 of 6", about 26 min on c7fe144f) builds six more medium worlds for its rows, and its control one more. About a minute more on CI in that job. The rows build the first PC's world once and reuse it, to keep it at that.

## Files

- `net/world.gd` (new) and `net/world.gd.uid`.
- `net/handshake.gd`: PROTO 9, `world`, `theirWorld`, `worldDiff`, `worldBlind`, `DIFFERENT_WORLDS`; the hello sends and compares the world.
- `net/host.gd`: takes the digest.
- `net/lan.gd`: the log line.
- `net/tools/lan_check.gd`: the rows and the control.
- Docs: `rollback.md` section 11, `lan-v1.md` (the table row), `a1-wave2.md` and `planet-sizes-net.md` (the A3 hello moves to PROTO 10), and `world-digest-proposal.md` (marked as built).

## Not in this park

The running digest doesn't read a ring built during a calm-moment turn (`S.epoch.sh`). That is the proposal's follow-on, not asked for here.
