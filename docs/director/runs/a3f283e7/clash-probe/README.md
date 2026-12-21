# Clash probe (B0): why beam clashes are missed, measured

Encounter, 21 December, for the EP's brief: Game Design's co-op-setups.md Part B, piece B0. This changes nothing in the game.

## Files

- `add-clash-probe.patch` adds `sim/director/tools/clash_probe.gd` and its `.uid`. This is Encounter's own path, so it needs no grant. It's a headless probe, not a check, and isn't in CI.
- `b0-clash-misses.md` is the read: the answer window by stage, range and ground stop, misses by cause, and the front's real hit-stop. It belongs in docs/director/ when it lands.

The run files (the probe's `--out` JSON) stay in Encounter's scratch.

## Checked

- The patch applies on main af27d5cf6 and a3f283e7e with `git -c core.autocrlf=false -c core.eol=lf apply --check`.
- The patch, the read and this README have 0 CR bytes, no local paths and no he/his/him, and `node tools/content-screen.mjs` exits 0.
- The probe ran clean (exit 0, no script errors) on main d33d4fb7e, in plain data and in Orb's state (`node tools/orb-state.mjs`: 57 keys of 54 rows). It ran one Godot at a time, below normal priority, on a busy machine:
  - the grid twice, once in each data;
  - computer duels: 40 Medium and 20 Easy in Orb's state, 40 Medium in plain data.
- The two Orb's-state duel runs (the first and the one after the never-fired split was added) gave the same totals, so the reads are deterministic.
- It sets up only its own matches (places, tier, ki, the computer's level). It changes no game code or data.
