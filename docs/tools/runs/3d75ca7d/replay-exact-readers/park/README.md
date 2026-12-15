# The replay readers refuse a file made with the dials moved

Tools, 2026-12-15. EP's note (Rendering's): a report file written with Orb's dev dials off their start step now says `"replayExact": false` (docs/tools/pending/report-file-dials, landed), and my readers did not look for it, so such a file would be replayed on the data and **diverge**, with a message that blames the tree ("is this tree the commit it was made with?").

## What it does

Each reader now stops at once on a file with `replayExact` false, with plain words, naming the file's own Settings line: *"it was made with Orb's dev dials moved (replayExact false), so it does not play back on the data; settings: dial_arrival=1"*. Refused, not warned: the run could only give another match's numbers.

| Reader | Files | What it does on such a file |
| :-- | :-- | :-- |
| `tools/flash/record_check.gd` | | prints "NOT A REPLAY: ...", exit 2 |
| `tools/flash/match_events.gd` | | `read_file` answers `{ok: false, why: ...}`; one new self-test row |
| `tools/flash/stretch_causes.gd` | | prints the words, exit 2 |
| `tools/feel/feel.gd` | | prints the words, exit 2 |
| `tools/flash/match-flash-read.mjs` | | `readRecord` throws the words (so the page driver stops before a capture); one new self-test row |

A file with no such field, or `true`, reads as before.

| Patch | sha1 (12) | Owner |
| :-- | :-- | :-- |
| `replay-exact-readers.patch` | `8ef5071686a0` | **Tools** (all files are `tools/**`; no grant) |

Cut on `d59fb625c`.

## Checks (scratch clone at `d59fb625c`)

- `match_events.gd --self-test`: 11 checks, 0 failed (the new row: a file made with the dials moved is refused and says why).
- `match-flash-read-selftest`: ok, 15 checks (new row: it throws with the words and the settings; a file with `replayExact` true reads).
- A file with `replayExact` false and an empty replay, run through **`record_check`, `stretch_causes` and `feel`**: each prints the words and stops, before it touches the replay.
- `feel-selftest`: ok (its Godot rows skip without the kept build, as always); 0 CRLF; content screen 0 hits.
- Not run: any run on a real saved match (none made with a dial moved exists yet); a file without the field takes the old path unchanged.
