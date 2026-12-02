"""well_latch.py <tree>: the well's latch reads a point rush in his own approach (a capped or committed snap) as his own (Encounter's ask,
via the EP, 2026-12-02). One line in SimWell._latch, and its comment. Scratch tool (Simulation)."""
import sys
p = sys.argv[1] + "/sim/core/well.gd"
s = open(p, encoding="utf-8", newline="").read()
old_doc = """## The latch, for every body before any silence is read: launched, down, dropped, stunned, or a rush with no target (a send's
## slide or drift; an approach's has one) clears it; his own input once free sets it again. Returns whether something else
## has him this tick."""
new_doc = """## The latch, for every body before any silence is read: launched, down, dropped, stunned, or a rush with no target (a send's
## slide or drift; an approach's has one) clears it; his own input once free sets it again. Returns whether something else
## has him this tick. A rush with no target while his approach is in hand is his own: a capped or committed snap flies to a point
## (Encounter's snap rules), and its point rush ends before the approach does."""
old = "\t\tor (f.rush != null and f.rush.tgt == null)\n"
new = "\t\tor (f.rush != null and f.rush.tgt == null and not SimDir.approaching(f))\n"
assert s.count(old_doc) == 1 and s.count(old) == 1, "the latch isn't as parked"
s = s.replace(old_doc, new_doc).replace(old, new)
open(p, "w", encoding="utf-8", newline="").write(s)
print("well_latch: the line and its comment")
