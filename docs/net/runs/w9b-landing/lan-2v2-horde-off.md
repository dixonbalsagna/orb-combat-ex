# lan-2v2-horde-off: NetLan's two-fight setups say "horde": false (Netcode, 2026-12-07)

**The EP's brief:** the `net/lan.gd` hardening approved for after Orb's LAN horde build. It rides the next window.

| Patch | Owner | sha1 | Files |
| :--- | :--- | :--- | ---: |
| `lan-2v2-horde-off.patch` | Netcode (`net/lan.gd`) | `2c858355e60c` | 1 |

**How to apply:** on main `fdc0ed4dc`, with `git -c core.autocrlf=false apply`. It has no CRLF.

**What it changes:** `NetLan.SETUP2` and `SETUP2X` (the LAN kit's `--lan-2v2` and `--lan-2v2-together`) each gain `"horde": false`, with one comment line.

**Why:**
- `SimCore.newMatch` reads a setup that names no `"horde"` as the horde switch (`data/fight/horde.json`).
- In a build with the switch on, the two-fight setups asked for a horde run, which has no two-fight form. They got five bodies in one fight and no stage.
- `NetLan`'s two-fight code then stopped on `S.stage` being null. That is how `lan_check`'s two-fight rows stopped on the s482 copy with the switch on (`docs/net/runs/b8d8eeba/horde-lan-pick/`).
- The menu never makes these setups; only the v1 kit's command line and the checks do.

**Golden-neutral:**
- With the switch off (main), `false` is the default, so every match is as before.
- The 1v1 `SETUP` is unchanged. It names no horde, so the switch decides, as the menu's network match does.
- The LAN match key holds the setup, so the two-fight keys' text changes. Both PCs run one build, so nothing is refused. PROTO stays 10.

**Checks** (`docs/net/runs/fdc0ed4d/lan-2v2-horde-off/`):

| Check | Switch | Result |
| :--- | :--- | :--- |
| `lan_check.gd` | off | LAN: 0 check(s) failed |
| `lan_cards_check.gd` | off | LAN CARDS: 0 check(s) failed |
| `two_pc_check.gd -- --self-test` | off | 0 failed |
| `two_pc_check.gd -- --self-test --setup=fights2` | **on** | 0 failed: SETUP2 plays two fights |
| `zz_2v2_horde.gd` (probe) | off and on | 5 of 5 each. With the switch on: the 1v1 a horde run; SETUP2 and SETUP2X two fights; SETUP2 without the key a horde run of 5 bodies in one fight (the case this closes) |

No enet, discovery or addr check was run locally.

## The second patch: the checks' own two-fight setups (the EP's yes, 2026-12-07; low priority)

| Patch | Owner | sha1 | Files |
| :--- | :--- | :--- | ---: |
| `checks-2v2-horde-off.patch` | Netcode (`net/tools/lan_check.gd`, `net/tools/rollback_check.gd`) | `42b8f27557ce` | 2 |

**How to apply:** on main `fdc0ed4dc`, after the first patch or without it (the files don't overlap), with `git -c core.autocrlf=false apply`. It has no CRLF.

**What it changes (two lines, each with its comment):**
- `lan_check.gd`'s `_run`: its two-fight setup names `"horde": false`.
- `rollback_check.gd`'s `"fights"` row names `"horde": false`.
- No other two-fight literal is in `net/`. The other checks use `NetLan.SETUP2` and `SETUP2X`, which the first patch covers.

**Golden-neutral:** with the switch off (main and CI), `false` is the default, so the checks play the matches they always played.

**Checks, both patches applied** (`docs/net/runs/fdc0ed4d/checks-2v2-horde-off/`):

| Check | Switch | Result |
| :--- | :--- | :--- |
| `lan_check.gd` | off | LAN: 0 check(s) failed |
| `lan_cards_check.gd` | off | LAN CARDS: 0 check(s) failed |
| `two_pc_check.gd -- --self-test` | off | 0 failed |
| `rollback_check.gd -- --setup=fights` (CI-style arguments) | off and **on** | PASS, 1800 comparisons, 0 failures on both. With the switch on the numbers are the same as off: the row plays the same two fights |
| `rollback_check.gd -- --setup=fights2` (CI's row) | **on** | PASS, 1800 comparisons, 0 failures |
| `lan_check.gd`, for information | **on** | Every row ran, the two-fight rows too, with no script error. 3 failed: the rematch rows, which end the 1v1 with a staged KO that doesn't end a horde run |

**Still horde-blind, by choice:** `lan_check`'s rematch rows stage a KO to end the first match. On a tree with the switch on, that never ends a horde run. The s482 variant ended the run with `S.horde.over` instead, and the rows passed (`docs/net/runs/b8d8eeba/horde-lan-pick/`). Making that the check's own rule is a few lines in `lan_check.gd`. CI runs with the switch off, so it isn't needed now.
