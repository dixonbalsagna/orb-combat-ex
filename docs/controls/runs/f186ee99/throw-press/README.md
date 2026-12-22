# Park: the throw's press, checked

Controls & Game Feel, 22 December 2026. `throw-press.patch` b22540756c56. No game code, no data, no switch: a check and a page.

- `sim/input/test/throw_press_test.gd` (+uid): stick and key shapes through the input hub into a duel, counted as thrown or not. CI picks it up with the other `sim/input/test` checks.
- `docs/controls/the-throw-press.md`: what gets the throw and what doesn't, the line for Orb, and what Encounter's switch should read. Read that.

Run at eec04529, then in Orb's state at f186ee99: **103 checks, 0 failed, thrown 46, not thrown 51.** `--shapes=` was tried with two made-up shapes: 4 checks, 0 failed. lint-horde-default ok, lint-determinism ok, content screen exit 0. Applies on 0ecb29c7.

Apply from the repo root:

```powershell
git apply docs/controls/pending/throw-press/throw-press.patch
```

Not covered: a real thumb (no stick recording exists), the pad's motor (the check reads the rumble asked for), and where the body goes (Encounter's switch is not in yet).
