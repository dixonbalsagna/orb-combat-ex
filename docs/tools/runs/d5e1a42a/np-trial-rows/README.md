# np-trial-rows: Game Design's 12-20 Pile-On switches in Orb's build (Tools, 2026-12-20)

From Encounter's note `docs/director/np-trial-rows-2026-12-20.md`. Re-cut on 13aac01e8 plus batch 2 (the EP's list): apply after batch 2. 0 CR bytes.

## Now: six rows

| Patch | Owner | sha1 |
| :--- | :--- | :--- |
| `np-trial-rows.patch` | Tools | bd9f2c17 |
| `grant-netcode-trial.patch` | **Netcode (needs its OK)**: `net/tools/trial.gd` | 04e7a5bd |

The two land together: the data job fails a row that Netcode's trial setup does not know.

Rows: `pile_tough`, `pile_juggle` (needs `fall_flight`), `pile_knock`, `pile_charge`, `pile_beams` (needs `beam_trial`), `pile_energy`.

## Later: the waves row

`np-waves-row.patch` with `grant-netcode-waves.patch`, on top of the pair above, **after Netcode's waves-hello and UI's Waves row**. It turns `play.hostWaves` on, so a run becomes 6 waves unless the host picks another number (today 8).

## Checked (first cut, on f37e2c9dc; the re-cut: data job 43/43, 48 and 49 rows ok, rollback_check pileon passes)

- Six rows: data job 43/43; `trial-switches --check` 45 rows ok; its self-test, orb-state's, desktop-local-build's and build-changes' pass.
- Six rows, headless on main's data: rollback_check `--setup=pileon` and `--setup=trial` pass (2 sessions, 120 hash comparisons, 0 failures each); lan_check 0 failed. No script errors.
- With the waves row on top: 46 rows ok; rollback_check `--setup=pileon` passes; orb-state sets and reads back 52 keys of 49 rows, 0 wrong; validate 0 errors.

## Not done

- A full `horde_check --trial` with the rows in: Encounter's, on this cut.
- `tools/friend-switches.json` is unchanged, so the friend's copy keeps all seven **off**. Adding them is a separate decision.
