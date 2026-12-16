import sys
p=sys.argv[1]
s=open(p,encoding='utf-8',newline='').read()
def sub(old,new,count=1):
    global s
    assert s.count(old)==count,(old,s.count(old))
    s=s.replace(old,new)
# QA's own checks beside Encounter's counts
sub('var args: Dictionary = {}\n','var args: Dictionary = {}\nvar q: Dictionary = {}\n')
sub('\tvar cap: int = int(args.get("ticks", str(DirHorde.capTicks() + 600)))\n',
    '\tvar cap: int = int(args.get("ticks", str(DirHorde.capTicks() + 600)))\n\tq = {"pre": {}, "wind": {}, "run": {}, "heldMax": 0, "held2s": 0, "warnedNotRear": 0, "rearNotWarned": 0, "off": [], "leadMin": 1000000, "leadShort": 0, "warnedLanded": 0, "rearAtLandUnwarned": {}, "rearAtLand": {}, "blows": 0, "lastWarn": [-1000000, -1000000], "lastLand": [-1000000, -1000000], "warnGapMin": [1000000, 1000000], "landGapMin": [1000000, 1000000], "gapTicks": DirHorde.rearGap() if DirHorde.rearOn() else 0}\n')
sub('\t\t\t\t\t\t"horde_wind":\n','\t\t\t\t\t\t"horde_wind":\n\t\t\t\t\t\t\t_qaWind(S, actor, String(e.source) == "behind", n)\n')
sub('\t\t\t\t\t\t"horde_pack":\n','\t\t\t\t\t\t"horde_pack":\n\t\t\t\t\t\t\t_qaLand(S, actor, String(e.source), String(e.text), n)\n')
sub('\t\t_stay(S, r, n)\n','\t\t_stay(S, r, n)\n\t\t_qaHeld(S, r)\n')
sub('\t_rearSum(r, n)\n','\t_qaDone()\n\tr["qa"] = q\n\t_rearSum(r, n)\n')

sub('\t\t_heldScan(S, r, n)\n','\t\t_heldScan(S, r, n)\n\t\t_qaPre(S, n)\n')
s+='''

## QA: the rule's geometry worked out here (within 60 degrees of directly behind the way the player faces, side view, no further than 4 body heights): [inside, the cosine off dead astern, the distance in body heights]
func _qaIn(a, f) -> Array:
	var beh: float = -float(a.face) * SimWrap.sdx(a.x, f.x)
	var dy: float = f.y - a.y
	var hyp: float = sqrt(beh * beh + dy * dy)
	var c: float = beh / hyp if hyp > 0.0 else 0.0
	var d: float = DirBands.dist(a, f) / DirBands.BH
	return [beh > 0.0 and c >= 0.5 and d <= 4.0, snappedf(c, 0.001), snappedf(d, 0.01)]


func _qaWind(S: SimState, k: int, warned: bool, n: int) -> void:
	var s: int = int(S.horde.mark[k])
	if s < 0 or s >= n:
		return
	var z: Array = _qaIn(S.fighters[s], S.fighters[k])
	var before: Array = q.pre.get(k, z)
	if warned != bool(z[0]) and warned != bool(before[0]):
		q["warnedNotRear" if warned else "rearNotWarned"] += 1
		if q.off.size() < 12:
			q.off.append([S.tick, warned, z[1], z[2]])
	q.wind[k] = [S.tick, warned, s, S.fighters[s].face]
	if warned:
		q.warnGapMin[s] = mini(int(q.warnGapMin[s]), S.tick - int(q.lastWarn[s]))
		q.lastWarn[s] = S.tick


func _qaPre(S: SimState, n: int) -> void:
	var m: Dictionary = {}
	for k in range(SimHorde.seats, S.fighters.size()):
		var t: int = int(S.horde.mark[k])
		if t >= 0 and t < n and not S.fighters[k].out:
			m[k] = _qaIn(S.fighters[t], S.fighters[k])
	q["pre"] = m


## A pack blow resolving (hit, guarded, blocked, miss or dodged): hit, guarded and blocked name the player as the actor and the body as the source.
func _qaLand(S: SimState, actor: int, source: String, outcome: String, n: int) -> void:
	var k: int = actor
	if actor < SimHorde.seats:
		k = -1
		for j in range(SimHorde.seats, S.fighters.size()):
			if String(S.fighters[j].keys) == source:
				k = j
	if k < 0 or not q.wind.has(k):
		q["unmatched"] = int(q.get("unmatched", 0)) + 1
		return
	var w: Array = q.wind[k]
	q.wind.erase(k)
	q.blows += 1
	var s: int = int(w[2])
	if bool(_qaIn(S.fighters[s], S.fighters[k])[0]) and bool(q.pre.get(k, [false])[0]):
		var key: String = ("warned " if bool(w[1]) else "unwarned ") + outcome
		q.rearAtLand[key] = int(q.rearAtLand.get(key, 0)) + 1
	if bool(w[1]):
		q.warnedLanded += 1
		var lead: int = S.tick - int(w[0])
		q.leadMin = mini(int(q.leadMin), lead)
		if lead < 30:
			q.leadShort += 1
		q.landGapMin[s] = mini(int(q.landGapMin[s]), S.tick - int(q.lastLand[s]))
		q.lastLand[s] = S.tick
	elif bool(_qaIn(S.fighters[s], S.fighters[k])[0]) and bool(q.pre.get(k, [false])[0]):
		var how: String = outcome + (", you turned" if S.fighters[s].face != w[3] else ", it came round")
		q.rearAtLandUnwarned[how] = int(q.rearAtLandUnwarned.get(how, 0)) + 1   # wound up outside the rear third, in it as it arrives


## How long one body is held back without a break (the rule's read).
func _qaHeld(S: SimState, r: Dictionary) -> void:
	if not DirHorde.rearOn():
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if r.hq.held.has(k) and S.fighters[k].hd.phase == 2 and DirHorde.rearHeld(S, S.fighters[k]):
			q.run[k] = int(q.run.get(k, 0)) + 1
		elif q.run.has(k):
			_qaEndRun(int(q.run[k]))
			q.run.erase(k)


func _qaEndRun(t: int) -> void:
	q.heldMax = maxi(int(q.heldMax), t)
	if t > 120:
		q.held2s += 1


func _qaDone() -> void:
	for k in q.run:
		_qaEndRun(int(q.run[k]))
	q.erase("run")
	q.erase("wind")
	q.erase("pre")
'''
open(p,'w',encoding='utf-8',newline='').write(s)
