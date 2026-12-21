# Package routes check fix for the chain (Tools, 2026-12-21)

For the EP: the desktop package self-test (`tools/desktop-package-selftest.mjs`, "routes: the real tree, locked, with net/ excluded and a macOS preset, has no problem") flags four lines in the chain tree. **The check is right and should not be loosened**: Legal RL-374 (1) is that no packed script but `render/core/main.gd`'s one guarded line names `res://net` or a network class. So the fix is in what the desktop package carries. One patch, `package-routes-fix.patch` (sha1 in the report; applies on the s580 chain tree; 0 CR bytes by node count; frozen until you commit it).

- **`render/tools/flash_capture.gd:155,157`.** This file is packed in every build (`main.gd` types `FlashCapture`), so it cannot be excluded. Its net capture step moves to the new `render/tools/flash_capture_net.gd` (same lines, a static `start`) plus its `.uid`; `flash_capture.gd` now names only that file's path, never `res://net`. The three desktop presets' `exclude_filter` name the new file beside `net/*`. The Web preset is unchanged (it packs net/ and the new file, so two-sided capture works as before). Behaviour is the same: with net/ or the new file missing the capture says "net= needs a build that packs net/".
- **`sim/input/test/auto_target_manual_test.gd:43` and `ring_up_test.gd:148`** (`NetSession.predictWord`). They are tests that nothing in the game loads and CI runs from the source tree; the three desktop presets' `exclude_filter` now name `sim/input/test/*`, as `sim/core/tools/*` and the other tool folders already are. The check reads the Windows preset's filter, so it skips them.
- It changes the **pack's file list** (three desktop presets, fewer files); the friend build record's expected pack hash is not yet set, so nothing to re-record.

**Needs a grant** (not Tools' files): `render/tools/flash_capture.gd` (Rendering / Netcode's online-capture grant). The edit is the one function `_start_net` plus a constant.

## Checked on a clone of s580 (not touched)

`node tools/desktop-package-selftest.mjs`: **272 checks ok**. `--import` clean, `flash_capture.gd` and `flash_capture_net.gd` both parse. `node tools/ci-local.mjs` was running at report time. Note: the chain tree has untracked `.gd.uid` files after an import (net/online.gd.uid, net/online_code.gd.uid, net/webrtc.gd.uid, net/webrtc_transport.gd.uid, net/tools/capture_check.gd.uid, net/tools/online_code_check.gd.uid, net/tools/webrtc_check.gd.uid, audio/tools/render_pile_on_end.gd.uid): the chain should carry them if the repo tracks uids.
