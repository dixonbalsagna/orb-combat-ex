# online-guard: `online_play` held like `lan_play` (Tools, 2026-12-22; Legal RL-374, RL-508)

Patch: `online-guard.patch` (sha1 77ee807d7131528ee511bdebdfcf7821d25db02a), Tools' files only. It goes on proof/next, where `render/core/main.gd:209` loads Netcode's link behind `lan_play or online_play`.

- **The guard** accepts `lan_play` alone, or exactly `(UiData.feature("lan_play") or UiData.feature("online_play"))` in its place. Any other "or" is refused.
- **`online_play` is read, never set** by a packed script, argument or saved file, and is off or absent in any package without `net/` (features.json and the packed bytes).
- **Friend's copy:** its switch list may not set `online_play` as a row or extra; it comes only through the list's `"online"` field, which is not wired yet (docs/tools/friend-online-step.md). The read of the built program faults `lan_play` always, and `online_play` only when the program holds no `net/`.
- **Not held here:** RL-508's "`online_play` alone opens no home-network socket". It rests on `main.gd:211` (`lanOn` is set from `lan_play`) and Netcode's own check.

From the patch on 3002c8ee6: desktop-package self-test 284 ok, desktop-local-build 69/0, friend-program-read 47 ok, linux-start-check 16 ok.
