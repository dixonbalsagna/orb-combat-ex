import sys, os
# Scratch instrument, on top of cc_instrument.py: each struggle keeps its start point (the beam_struggle start cue's x, 0 at the
# struggle's A's hands; A is "by"), both sides' last fire ticks, and whether the fronts met in space (a beam_meet that tick, its point).
p = os.path.join(sys.argv[1], 'qa/godot/combat_core.gd')
s = open(p, encoding='utf8', newline='').read()


def once(a, b):
    global s
    assert s.count(a) == 1, (a[:80], s.count(a))
    s = s.replace(a, b)


once('''				_m.struggles.append({"by": who, "t": t, "winner": -2, "how": ""})\n''',
     '''				_m.struggles.append({"by": who, "t": t, "winner": -2, "how": "", "mid": snappedf(float(e.x), 0.01), "fire": [_lastFire[0], _lastFire[1]], "meet": -1.0})\n''')
once('''				_m.meets.append({"t": t, "mid": float(int(x)) / 100.0, "a": who, "fire": [_lastFire[0], _lastFire[1]]})\n''',
     '''				_m.meets.append({"t": t, "mid": float(int(x)) / 100.0, "a": who, "fire": [_lastFire[0], _lastFire[1]]})\n'''
     '''				if not _m.struggles.is_empty() and int(_m.struggles[-1].t) == t:\n					_m.struggles[-1].meet = float(int(x)) / 100.0\n''')
open(p, 'w', encoding='utf8', newline='').write(s)
print('struggle start points recorded', p[-60:])
