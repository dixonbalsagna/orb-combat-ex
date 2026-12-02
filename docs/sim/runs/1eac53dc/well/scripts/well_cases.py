"""well_cases.py <tree>: Tools' self-test fixture and cases for data/fight/well.json in a scratch tree (Simulation, scratch)."""
import json
import os
import shutil
import sys

T = sys.argv[1]
F = "data/fight/well.json"
S = "fight-well.schema.json"
shutil.copyfile(os.path.join(T, F), os.path.join(T, "tools/fixtures/virtual", F))


def c(id_, mut, expect):
    return {"id": "fight-well-" + id_, "schema": S, "mutate": [dict({"file": F}, **mut)], "expect": expect}


cases = [
    c("valid", {"set": {"/schema": "fight.well/1"}}, None),
    c("key-required-enabled", {"del": ["/enabled"]}, {"rule": "required", "pointer": ""}),
    c("version", {"set": {"/schema": "fight.well/2"}}, {"rule": "const", "pointer": "/schema"}),
    c("type-enabled", {"set": {"/enabled": "yes"}}, {"rule": "type", "pointer": "/enabled"}),
    c("draw-mode", {"set": {"/draw/mode": "always"}}, {"rule": "enum", "pointer": "/draw/mode"}),
    c("draw-cap-range", {"set": {"/draw/cap": 1.5}}, {"rule": "maximum", "pointer": "/draw/cap"}),
    c("quiet-integer", {"set": {"/draw/quietTicks": 1.5}}, {"rule": "type", "pointer": "/draw/quietTicks"}),
    c("heft-base-zero", {"set": {"/size/heft/base": 0}}, {"rule": "exclusiveMinimum", "pointer": "/size/heft/base"}),
    c("heft-required", {"del": ["/size/heft/formStep"]}, {"rule": "required", "pointer": "/size/heft"}),
    c("unknown-key", {"set": {"/snap/outrun": True}}, {"rule": "additionalProperties", "pointer": "/snap/outrun"}),
]
p = os.path.join(T, "tools/fixtures/cases.json")
t = open(p, encoding="utf-8", newline="").read()
anchor = '    {\n      "id": "fight-vitals-valid",\n'
assert t.count(anchor) == 1
nl = "\r\n" if "\r\n" in t[:2000] else "\n"
block = ""
for x in cases:
    s = json.dumps(x, indent=2, ensure_ascii=False)
    block += "\n".join("    " + ln for ln in s.split("\n")) + ",\n"
t = t.replace(anchor, block.replace("\n", nl) + anchor)
open(p, "w", encoding="utf-8", newline="").write(t)
print("ok: %d cases" % len(cases))
