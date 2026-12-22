# The friend package's online step (Tools, 2026-12-21; on paper, nothing written yet)

The friend build refuses while `tools/friend-switches.json` says `"online": null`. This is what I change once Netcode's `docs/net/pending/online-row` (three patches, never run) is on main.

## What changes

| # | Where | Change |
| :--- | :--- | :--- |
| 1 | `tools/friend-switches.json`, `tools/friend.mjs` | `"online"` becomes one row in the same shape as an `extra` key: `ui/data/features.json` `features.online_play`, from false to true. It is applied and read back with the rest, and its presence still says "fetch the add-on" |
| 2 | `tools/friend.mjs`, `tools/desktop-local-build.mjs` | In the scratch copy only, the friend's desktop presets change their exclude from `net/*` to `net/tools/*`. `render/tools/flash_capture_net.gd` and the test folders stay out |
| 3 | `tools/desktop-package.mjs` (`verify`) | Today every package is refused if it holds anything from `net/`. The friend's online copy alone is allowed it, **requires** `net/lan_link.gd`, and is still refused for anything under `net/tools/` |
| 4 | `tools/desktop-local-build.mjs` | **The package step copies only the program on Windows and Linux.** The add-on's library is exported beside the program, so it has to be copied too, checked by size and checksum, and listed in the record. On a Mac it is inside the app: check the signature still verifies |
| 5 | `tools/friend-state.mjs` | `apply` sets the online row too, so the runners' readings and start checks see the same menu a friend does. `read` requires `online_play` on and `lan_play` absent or off |
| 6 | Self-tests | A case for each row above, and one that fails when the library is left out |

The words are already written and held word for word (PW-7, PW-7M, PW-7L, the add-on's notice and licence texts, the firewall lines).

## Checks before a copy goes out

1. The build's own read-back, on Orb's PC. It prints the pack's file-list hash.
2. `friend-read-windows` with that hash as `expect_pack_hash`: green means a passing reading of the same packed files.
3. The Mac and Linux start checks on the same commit. The Online row is added at the bottom of the mode list, so the scripted key paths should be unaffected; the runs confirm it.
4. The online screen read on both sides, with the other player's presses arriving late (`friend-copy-plan.md`, row 3).

## Needs from others

- **Netcode:** `online-row` run and landed. Confirm nothing the game loads is under `net/tools/`.
- **Netcode:** a network match writes its saved file beside the program. Inside a Mac app that may be read-only.
- **Netcode and UI:** a network match takes its mode from `fight/horde.json`, not from the host's choice (`orb-state-to-main.md`). The friend list turns Pile-On on, so a friend's online match is a Pile-On.
- **Legal:** the words above still describe what the copy does.
- **A real try between two machines.** No check here does that, and nobody runs a network test on Orb's PC.
