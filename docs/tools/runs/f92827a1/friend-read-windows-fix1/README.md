# Probe round 1: two bugs, fixed (Tools, 2026-12-20)

Run 50686597529 (the first dispatch of `friend-read-windows.yml`, commit 3273618aa, 4 minutes, nothing built) failed in its first step. The runner was proved hosted (`github-hosted`, image `win25-vs2026 20261213.340.1`), then a number check stopped the job. **Cause 1, the workflow:** `printf '%s' "${EXPECT}" | grep -Eq '^(hash)?$'` with an empty `expect_pack_hash` sends grep no line at all, and `grep -q` then finds no match. All three input checks now use `printf '%s\n'`.

Looking for the same kind of fault before spending another round, I read the key script again and found **cause 2, which would have failed the next run:** PowerShell variable names are not case-sensitive, so `$frames = Join-Path $Out 'frames'` replaced the `-Frames` parameter (600) with a path, and the recording loop would have computed a path plus a number. The folder variable is now `$pics`.

`friend-program-read-selftest.mjs` gets two checks that would have caught each (31 checks; I put the old files back and both failed, then restored the fix): every `printf` piped to `grep` ends in a newline, and no variable the script assigns shares a name, in any letter case, with a parameter.

One patch, `friend-read-windows-fix1.patch` (3 files: the workflow, the script, the self-test), applies on main now. Checked: self-test 31, `check-workflows` ok. Not run on a runner: that is the next dispatch, after you commit and push this.

I have not run the key script against a window, and cannot: more faults of this kind may remain, each costing a round.
