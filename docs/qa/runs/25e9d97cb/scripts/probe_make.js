// node probe_make.js <a tree's qa/godot/wave_read.gd> <out wave_w8.gd>
// The window 8 read's extra measures, added to a copy of the wave collector (scratch only; the same probe on both trees). Each is a pure read.
//   d0       units along the ground from the fighters' midpoint to the nearest building the fight can reach (WorldStructures.near's index) at tick 0 (the clear opening)
//   t1       sim seconds until a fighter is first within 1,500 units of a standing building; fall1, until the first building falls
//   near/town/n   samples every 30 ticks before the KO: a fighter within 1,500 units of a standing building / of a building of a settlement (10 buildings or more)
//   nodmg    the longest stretch, s, with no damage event (before the KO)
//   busyMax  per slot, the longest stretch, s, out of control ("launched", "down" or "dropped"; "locked" is an exchange he plays); busy8, how many ran over 8 s
//   lauMax   per slot, the longest stretch, s, in "launched" (one journey, or journeys with no free tick between); lau4, how many over 4 s
const fs = require('fs');
const [src, out] = process.argv.slice(2);
let t = fs.readFileSync(src, 'utf8').split('\r\n').join('\n');
function rep(a, b) { const n = t.split(a).length - 1; if (n !== 1) throw new Error(`anchor found ${n} times: ${a.slice(0, 80)}`); t = t.split(a).join(b); }
rep('\t_places_start(S)\n', '\t_places_start(S)\n\t_w8_start(S)\n');
rep('\t\t_places(S, t)\n', '\t\t_places(S, t)\n\t\t_w8(S, t)\n');
rep('\t_places_end(S)\n', '\t_places_end(S)\n\t_w8_end()\n');
rep('func _endGrab(a: int, how: String) -> void:', `var _w: Dictionary = {}
var _wTown: Dictionary = {}


func _w8_start(S) -> void:
	_w = {"near": 0, "town": 0, "n": 0, "d0": -1.0, "t1": -1.0, "fall1": -1.0, "gap": 0, "nodmg": 0, "busy": [0, 0], "busyMax": [0, 0], "busy8": [0, 0], "lau": [0, 0], "lauMax": [0, 0], "lau4": [0, 0]}
	_wTown = {}
	var count: Dictionary = {}
	var mx: float = SimWrap.wrap(S.fighters[0].x + SimWrap.sdx(S.fighters[0].x, S.fighters[1].x) * 0.5)
	var best: float = 1.0e18
	for b in S.buildings:
		count[int(b.place)] = int(count.get(int(b.place), 0)) + 1
	for bi0 in WorldStructures.near(S, mx, 60000.0):
		best = minf(best, absf(SimWrap.sdx(mx, S.buildings[bi0].x)))
	for p in count:
		if int(count[p]) >= 10:
			_wTown[p] = true
	_w.d0 = snappedf(best, 1.0) if best < 1.0e17 else -1.0


func _w8(S, t: int) -> void:
	if S.game.ko != null:
		return
	var fs: Array = S.fighters
	var dmg: bool = false
	for e in S.out.fx:
		if e.type == "damage" and float(e.amount) > 0.0:
			dmg = true
		elif e.type == "building_fall" and float(_w.fall1) < 0.0:
			_w.fall1 = snappedf(float(S.T), 0.01)
	_w.gap = 0 if dmg else int(_w.gap) + 1
	_w.nodmg = maxi(int(_w.nodmg), int(_w.gap))
	for i in range(2):
		var st: String = str(fs[i].state)
		var busy: bool = st == "launched" or st == "down" or st == "dropped"
		_w.busy[i] = int(_w.busy[i]) + 1 if busy else 0
		_w.busyMax[i] = maxi(int(_w.busyMax[i]), int(_w.busy[i]))
		if int(_w.busy[i]) == 481:
			_w.busy8[i] += 1
		_w.lau[i] = int(_w.lau[i]) + 1 if st == "launched" else 0
		_w.lauMax[i] = maxi(int(_w.lauMax[i]), int(_w.lau[i]))
		if int(_w.lau[i]) == 241:
			_w.lau4[i] += 1
	if t % 30 == 0:
		_w.n += 1
		var near: bool = false
		var town: bool = false
		for ri in range(2):
			for bi in WorldStructures.near(S, fs[ri].x, 1500.0):
				var b = S.buildings[bi]
				if absf(SimWrap.sdx(fs[ri].x, b.x)) <= 1500.0:
					if b.alive:
						near = true
					if _wTown.has(int(b.place)):
						town = true
		if near:
			_w.near += 1
			if float(_w.t1) < 0.0:
				_w.t1 = snappedf(float(S.T), 0.01)
		if town:
			_w.town += 1


func _w8_end() -> void:
	r["w8"] = {"d0": _w.d0, "t1": _w.t1, "fall1": _w.fall1, "near": _w.near, "town": _w.town, "n": _w.n, "nodmg": snappedf(float(_w.nodmg) / 60.0, 0.01),
		"busyMax": [snappedf(float(_w.busyMax[0]) / 60.0, 0.01), snappedf(float(_w.busyMax[1]) / 60.0, 0.01)], "busy8": _w.busy8,
		"lauMax": [snappedf(float(_w.lauMax[0]) / 60.0, 0.01), snappedf(float(_w.lauMax[1]) / 60.0, 0.01)], "lau4": _w.lau4}


func _endGrab(a: int, how: String) -> void:`);
fs.writeFileSync(out, t);
console.log('ok');
