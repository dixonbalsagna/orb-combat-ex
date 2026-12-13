# safety-read: the full tester-safety read in one command (Tools, 13 December)

**Patch:** `safety-read.patch`, sha1 `3ed7a8ad6a874d2977bfbe6d51bff59590826792`. New file `tools/flash/safety-read.mjs`; two lines in `ci.yml` (its self-test, in the flash self-test job). Nothing else changes.

**What it does.** Builds two web exports of one commit (as it is, and in Orb's full state), reads every Reduce flashing clip with `run-pixels.mjs`, one capture at a time and below normal, then takes each clip that did not pass again with the camera held, which names its owner. The page is rewritten after every clip. It records nothing in `release-pass.json`.

**The command** (from a checkout of the commit being read):

```powershell
node tools/flash/safety-read.mjs --work "$env:LOCALAPPDATA\Temp\orb-safety-read\a3f7f8bb" --commit a3f7f8bb9 --page docs/tools/runs/a3f7f8bb/safety-read/README.md
```

- **Order:** the 8 Pile-On clips, then the clips that did not pass the last full read, then the rest.
- **Stop:** a file named `STOP` in the work folder stops after the clip in hand; `STOP-NOW` (or Ctrl+C) stops at once and that clip is read again. The same command carries on. A read clip is never read again.
- **Two at once, if the EP allows it:** `--shard 1/2` and `--shard 2/2`, one session each, the same work folder.
- A newer commit needs a new work folder.

**Hours (from the last full read's times, one capture at a time):** readings of all 50 clips about 11 to 12; owners about 5 to 6 more. About 17 in all.

**Checked.** Self-test 11 checks; workflow lints; script table; content screen. `--prepare` built both exports of a3f7f8bb9 (about 2 minutes), and their benches match the two builds (`c1d72fc8d221da02` as it is; `a59505048f38b03e`, the same as tonight's LAN build, in Orb's state). On a mock page: stopped with `STOP-NOW` in the middle of a capture, carried on, read a passing and a strobing clip, and the retake named an owner; no browser was left. **Not checked:** no clip of the game has been read with it.
