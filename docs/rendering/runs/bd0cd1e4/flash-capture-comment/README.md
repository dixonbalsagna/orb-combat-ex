# Park: flash-capture-comment (Rendering, 2026-12-21)

A one-line comment fix in `render/tools/flash_capture.gd`, from the clash grants (`7b991c062`). The doc comment above `_clash` ended "The same in render/tools/flash_capture.gd", which is this file itself. It now names its mirror, `tools/flash/flash_worst.gd`.

`apply.patch` (1 file, 1 line, sha1 `333fdc4dff58`, LF only) applies on HEAD `bd0cd1e41` either alone or after Encounter's `docs/director/pending/sig-grants/grant-rendering-flash-capture-sig.patch` (check only). It changes no code. Tools' mirror self-test (`tools/flash/selftest.js`) compares function bodies only, not the `##` comments above them, so it is unaffected.
