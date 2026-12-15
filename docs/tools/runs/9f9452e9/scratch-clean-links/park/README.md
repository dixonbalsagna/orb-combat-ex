# scratch-clean counts a hard-linked file once, and only when it frees space

Tools, 2026-12-15. EP's note: Rendering's run reported 1,678 GB freed in 727 items while the drive's free space rose from 784 to 850 GB. The gap is the export templates `godot-run.sh` hard-links into every `fresh-*` folder (`ios.zip` has 767 links, about 1.93 GB counted each time).

## What it does

Removing the links is right and unchanged. **Only files with a single link are summed into the bytes;** a file with other hard links is counted apart. Each item's line says `(N with other hard links: not counted)`, and the summary says `plus N hard-linked file(s) removed (their space is freed only as the last link goes: not counted)`. The dry run says `to remove`.

| Patch | sha1 (12) | Files | Owner |
| :-- | :-- | :-- | :-- |
| `scratch-clean-links.patch` | `e1cfe3803fc6` | `tools/machine/scratch-clean.mjs`, `docs/tools/scratch-clean.md` | **Tools** |

Cut on `9f9452e92`.

## Checks

- Self-test **28 of 28** (two new rows): a 100,000-byte template linked into an old run folder is not in the total (a dry run reads under 20,000 bytes and one hard-linked file); after the real run the template's other copy is still there and only the link went.
- check-workflows ok; content screen 0 hits; 0 CRLF.
- The earlier figure the EP quoted comes from the old count; nothing deleted differs, only what is reported.
