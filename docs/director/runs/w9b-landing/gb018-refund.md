# Parked: GB-018, a flight strike stopped before its first tick gets its ki back; and the Medium pace note reworded (golden-neutral)

Encounter, 2026-12-07, on the EP's brief after window 9 landed (main fdc0ed4dc).

## 1. GB-018 (`gb018-refund.patch`)

**The bug** (QA's window 8 read, `qa/known-bugs.md` GB-018):
- A Y flight strike paid its ki, and on the same tick a stun (48 ticks) stopped it in `zip.gd`'s tell, with no refund.
- The tell refunded only when a brawl took him before his strike had a tick of its own.
- QA saw it in 1 of 179 flight strikes (§5c Easy, seed 56, tick 7174).

**Encounter's call** (the bug's closing step: "Game Design or Encounter says"):
- A flight strike stopped before it has a tick of its own gets its price back, whatever stopped it: a brawl, a stun, an exchange, or not being free.
- Only the match's end doesn't refund.
- One tick in, inside its tell, the price is kept as before.

**The change:**
- `sim/director/zip.gd`'s `_tell` widens the refund's condition from "a brawl took him" to anything but a knock-out.
- `_refundStart` says in the feed what stopped it. The brawl's line is unchanged.

**The check** (`flight_strike_check`), a Y strike stunned as in QA's case:
- **Late 0:** the press goes through the controls' call (`DirExchange.requestAttack`) and the stun lands before the tell's first tick. That's how a hit in the same tick lands, after the controls and before the director. It gets its ki back.
- **Late 1:** a tick later, the price is kept.

## 2. The Medium pace note (`ai-pace-note.patch`)

`data/director/ai.json`, Medium `paceMatch._note`: the length clause said "Medium computer-only length median 334 to 365 s on 30 seeds".

It now says what the reads show:
- the pace's effect on computer-only length is small, and neither read settles its sign;
- Encounter's 30 matches a side, on window 7's ground: means 340 to 359 s (+19, about ±24);
- QA's window 8 read with the old pace put back: +21 ± 19 s the other way.

It's a note only. The data's text hash changes (the replay header and the LAN handshake read it); the sim and the golden don't.

| Patch | Owner | What | sha1 | sha256 | Lines |
| :--- | :--- | :--- | :--- | :--- | ---: |
| `gb018-refund.patch` | Encounter | `sim/director/zip.gd` (`_tell`, `_refundStart`), `sim/director/tools/flight_strike_check.gd` (`_stunRun`, `_stun`) | 3ca8d36168213b1b9acc1840d9c378e89aff6a74 | df10263f5fc9e0c65fbcc0986c9a5dabd73b9f01ed2d1f77dead74007d73d816 | 46 added, 4 removed |
| `ai-pace-note.patch` | Encounter | `data/director/ai.json`: Medium `paceMatch._note`, the length clause | 37a3ba5102c3a9d4f9c0a17a9a97fdab84a5c12b | 01b9f8f85d44ca5f594fb3e1ac61288a65157ad70b8e0c797087afa2738334f7 | 1 added, 1 removed |

- **To apply,** at the repo root: `git -c core.autocrlf=false apply gb018-refund.patch ai-pace-note.patch`.
- They're cut on main fdc0ed4dc; main f27e3e6eb has no changes since in `sim/director` or `data/director`. No CRLF lines, no paths.
- On a clean export, the two give the tested files.
- The frozen mood-window parks (`in-bed`, `mood-r1-r2a`) still apply on top of them (`git apply --check`).

## Proof (scratch exports of fdc0ed4dc; records in `docs/director/runs/fdc0ed4dc/gb018-refund/`)

| Reading | Main plus the check's rows only (`w4/gbc`) | With the fix (`w4/gbt`) |
| :--- | :--- | :--- |
| `flight_strike_check` (`flight_strike3`) | **1 failed**: stunned before the tell's first tick, 18.16 ki paid, ki 41.93 → 42.01 (no refund) | **0 failed**: ki 41.93 → 60.17 (its 18.16 back, plus a tick's regen); a tick later, the price kept |
| `carryon`, `chase_tap`, `match_end`, `floorlift`, `press_decides` | | all pass |
| validate, determinism lint and self-test, two-fighter ratchet | | validate 351 files, 0 errors; lint ok; ratchet 329 against 365 |
| parity; the golden regenerated | | parity passed; **the golden is byte-equal to main's**: no golden match meets the case |

- `flight_strike` and `flight_strike2` in the same folders are the row's first two drafts, which didn't reproduce QA's case. In the first, the stun came after the press's tick, when the tell had already had its tick. The second didn't start the strike, because the flight strike's take-back reads LT's press.
- Neither draft is in the patch. Draft 1's rows are the "a tick later" case, which passes on both trees.
