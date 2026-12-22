# reach-match-tick: the keyboard check reads the right tick (Tools, 2026-12-22)

Patch: `reach-match-tick.patch` (sha1 5c305b84), only `tools/first-run/reach-match.sh`. Applies on 450e8c231.

My fault. A saved report's first "tick" is the mark of the match's **first** report, repeated in every later file (the keys are written in order, and `marks` comes before `tick`). The check compared that number with itself: "ticks 150 to 150" on run 51067488536, with the picture moving. It now takes the largest.

Checked with Godot writing a file in the recorder's key order: saved at 150 and 1950, the old reading gives 150 and 150, the new one 150 and 1950.

**So the Linux run proves nothing either way about the match playing on.** It needs one more run once this is on main.
