# landmarks-cache-verdict (World, 2026-12-18): CI fix

The World checks shard (5 of 7) on 65c34d355 failed on `landmarks_cache_check`: it printed `LANDMARKS CACHE: 0 check(s) failed (480 asks compared)`, and `tools/gate.mjs --verdict` takes a verdict line only when it ends at "failed". My fault: I ran the check itself, never through the gate. Made on 23e7dee61.

    git -c core.autocrlf=false apply docs/world/pending/landmarks-cache-verdict/landmarks-cache-verdict.patch

The count now prints on its own line, and the verdict line ends at "failed". Test code only.

## Checked ([results.txt](results.txt))

- `gate.mjs --verdict` on the fixed check: exit 0.
- **Negative control** (also the re-check after Netcode's `forget()` line): through the gate, exit 1, `20 check(s) failed`, 10 on each of the two seeds.
- The old line through `gate.mjs --verdict --log`: "no verdict line", exit 1 (the CI failure reproduced).
- Data job on a shallow copy of 23e7dee61 with the patch: 41 steps, 0 failed. `git apply --check`: clean; 0 CRLF.
