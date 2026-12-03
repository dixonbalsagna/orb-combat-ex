"""spell_fade_tools.py <tree>: Tools' grant for F7 (a) in a scratch tree: vitals schema key (required boolean), the self-test fixture, two cases."""
import json
import os
import sys

T = sys.argv[1]


def edit(rel, anchor, new, replace=True):
    p = os.path.join(T, rel)
    t = open(p, encoding="utf-8", newline="").read()
    n = t.count(anchor)
    assert n == 1, (rel, n, anchor[:80])
    t = t.replace(anchor, new if replace else anchor + new)
    open(p, "w", encoding="utf-8", newline="").write(t)


edit("tools/schemas/fight-vitals.schema.json",
     '            "fadeWhenTurned",\n            "turnedBackToCore",\n            "turnedBackWearMul"\n          ],\n',
     '            "fadeWhenTurned",\n            "turnedBackToCore",\n            "turnedBackWearMul",\n            "fadeInSpell"\n          ],\n')
edit("tools/schemas/fight-vitals.schema.json",
     '            "turnedBackWearMul": {\n              "type": "number",\n              "minimum": 0,\n              "maximum": 10\n            }\n          },\n',
     '            "turnedBackWearMul": {\n              "type": "number",\n              "minimum": 0,\n              "maximum": 10\n            },\n'
     '            "fadeInSpell": {\n              "type": "boolean"\n            }\n          },\n')
edit("tools/fixtures/virtual/data/fight/vitals.json",
     '      "turnedBackWearMul": 1.0\n    }\n',
     '      "turnedBackWearMul": 1.0,\n      "fadeInSpell": false\n    }\n')
cases = [
    {"id": "fight-vitals-type-fade-in-spell", "schema": "fight-vitals.schema.json",
     "mutate": [{"file": "data/fight/vitals.json", "set": {"/flee/wounds/fadeInSpell": 0}}],
     "expect": {"rule": "type", "pointer": "/flee/wounds/fadeInSpell"}},
    {"id": "fight-vitals-key-required-fade-in-spell", "schema": "fight-vitals.schema.json",
     "mutate": [{"file": "data/fight/vitals.json", "del": ["/flee/wounds/fadeInSpell"]}],
     "expect": {"rule": "required", "pointer": "/flee/wounds"}},
]
p = os.path.join(T, "tools/fixtures/cases.json")
t = open(p, encoding="utf-8", newline="").read()
anchor = '    {\n      "id": "fight-vitals-wear-mul-range",\n'
assert t.count(anchor) == 1
block = ""
for x in cases:
    s = json.dumps(x, indent=2, ensure_ascii=False)
    block += "\n".join("    " + ln for ln in s.split("\n")) + ",\n"
t = t.replace(anchor, block + anchor)
open(p, "w", encoding="utf-8", newline="").write(t)
print("ok")
