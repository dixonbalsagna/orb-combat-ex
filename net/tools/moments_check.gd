extends SceneTree
## The confirmed moments' check (net/moments.gd; docs/net/confirmed-moments.md): the partner inset's moments come out of a network match only as
## each tick finally ran, never as a guess a late input took back (Game Design's rulings-2026-12-20 section 8).
## For each seed, a straight run of the bots' inputs with no network keeps NetMoments.keep of every tick: the truth. Then for each profile two
## peers over the loopback (net/loopback.gd), run as a game runs them (presentOut: a tick's first run keeps its events for the game, a re-run's
## are dropped; the game's drain of the events every second frame, as a frame that ran two ticks leaves an earlier tick's in the list), each
## with keepFn = NetMoments.keep and its records taken every frame (takeKept), as the game's sim host takes them. Passes
## (exit 0) only if, for both peers on every profile:
##   - every tick 1..ticks is handed over once, in order, and each record's t is its tick (the stamp its events carry);
##   - each record equals the straight run's for that tick (NetMoments.digest);
##   - the peer's final state hashes as the straight run's (keep writes nothing in the state);
## and only if some tick's first run, the one the game drew, kept a record its final run didn't ("ghosts") on a profile that rolled back:
## else nothing was tested. It also fails when the straight runs kept no cue of the inset's kinds.
##   godot --headless --path . --script res://net/tools/moments_check.gd -- [--seeds=1,2] [--ticks=900] [--profiles=lan,p120,far] [--negative-control]
## The match is the Pile-On trial's (NetTrial.pileOnSetup, every trial switch on as rollback_check's --setup=pileon) with the juggle and the
## fall flight named in the setup, so slams happen; the bots brawl near the start (NetBot.brawler).
## --negative-control keeps each tick's first run only (NetSession.keepFirstOnly, the moments as the game drew them): passes only if the
## check catches it on every profile where a ghost happened, and on one at least.

var failures: int = 0
var kinds: Dictionary = {}   # cue kind or event type -> how many the straight runs kept


func _init() -> void:
	var seeds: Array = [1, 2]
	var ticks: int = 900
	var profiles: Array = ["lan", "p120", "far"]
	var control: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(s): return int(s))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--profiles="):
			profiles = Array(a.substr(11).split(","))
		elif a == "--negative-control":
			control = true
	var why: String = NetTrial.apply(true, true)
	if why != "":
		print("FAIL  " + why)
		quit(1)
		return
	NetBot.trial = true
	NetBot.brawler = true
	var setup: Dictionary = NetTrial.pileOnSetup()
	setup["juggle"] = true
	setup["hordeFlight"] = true
	var delay: int = 2
	print("Orb Combat EX confirmed moments check   Godot %s   Pile-On, juggle on   %d ticks   delay %d   profiles %s%s" % [Engine.get_version_info().string, ticks, delay, ", ".join(profiles), "   NEGATIVE CONTROL" if control else ""])
	print("kept: cues %s, events %s" % [", ".join(NetMoments.cues), ", ".join(NetMoments.types)])
	var caught: int = 0
	var missed: int = 0
	var ghostsAll: int = 0
	for seed in seeds:
		var ref: Dictionary = _straight(seed, setup, ticks, delay)
		print("seed %d  straight: %d ticks kept a cue, final %s" % [seed, ref.cueTicks, ref.final.substr(0, 12)])
		for name in profiles:
			var res: Dictionary = _peers(seed, setup, ticks, delay, NetLoopback.PROFILES[name], ref, false)
			ghostsAll += res.ghosts
			print("seed %d  %-5s %s: rollbacks %d, ticks run again %d; ghosts %d (with a cue %d): first runs the game drew that the final run took back; final ticks behind the picture %.1f a frame (max %d); keep %.1f us a run (max %d), %d runs" % [
				seed, name, "ok" if res.err == "" else "FAIL", res.rollbacks, res.resim, res.ghosts, res.cueGhosts, res.lagMean, res.lagMax, res.usMean, res.usMax, res.runs])
			if res.err != "":
				failures += 1
				print("FAIL  seed %d %s: %s" % [seed, name, res.err])
				continue
			if control and res.ghosts > 0:
				var bad: Dictionary = _peers(seed, setup, ticks, delay, NetLoopback.PROFILES[name], ref, true)
				if bad.err != "":
					caught += 1
					print("  control caught: %s" % bad.err)
				else:
					missed += 1
					print("FAIL  seed %d %s: the control kept the first runs and the check passed it" % [seed, name])
	print("straight runs kept: %s" % JSON.stringify(kinds, "", true))
	var inset: Array = ["horde_wind", "horde_break", "horde_fall", "horde_slam", "horde_down"]
	if inset.filter(func(k): return kinds.has(k)).is_empty():
		failures += 1
		print("FAIL  the straight runs kept none of %s: nothing the inset reads was tested" % ", ".join(inset))
	if ghostsAll == 0:
		failures += 1
		print("FAIL  no first run differed from its final run: no rollback ever took back a moment, so nothing was tested")
	if control:
		print("negative control: caught %d, missed %d" % [caught, missed])
		quit(0 if failures == 0 and missed == 0 and caught > 0 else 1)
		return
	print("PASS" if failures == 0 else "%d check(s) failed" % failures)
	quit(0 if failures == 0 else 1)


## The straight run: the bots' inputs, no network. {recs: per tick its record, cueTicks, final: the state's gameplay hash}.
func _straight(seed: int, setup: Dictionary, ticks: int, delay: int) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, setup)
	var bots: Array = [NetBot.new(seed, 0), NetBot.new(seed, 1)]
	var recs: Array = []
	var cueTicks: int = 0
	for t in range(ticks):
		var ins: Array = []
		for k in range(2):
			var p: int = NetSession.NEUTRAL if t < delay else bots[k].next()
			var w: int = 0 if t < delay else bots[k].word
			ins.append(NetSession.intentOf(p, w))
		SimCore.step(S, ins)
		var rec: Dictionary = NetMoments.keep(S, t)
		recs.append(rec)
		var any: bool = false
		for f in rec.fights:
			for c in f.cues:
				var k: String = String(c.kind) if c.type == "cue" else String(c.type)
				kinds[k] = int(kinds.get(k, 0)) + 1
				any = true
		cueTicks += 1 if any else 0
		S.out.feed.clear()
		S.out.fx.clear()
	var out := {"recs": recs, "cueTicks": cueTicks, "final": SimHash.stateHash(S).gameplay}
	SimCore.dispose(S)
	return out


## Two peers over the loopback, run as a game runs them, their records taken every frame. {err, rollbacks, resim, ghosts, cueGhosts, usMean, usMax, runs}.
func _peers(seed: int, setup: Dictionary, ticks: int, delay: int, profile: Dictionary, ref: Dictionary, control: bool) -> Dictionary:
	var L := NetLoopback.make(seed, setup, profile, delay, seed, seed * 31 + int(profile.ping), false, {"p1": false, "p2": false})
	var res := {"err": "", "rollbacks": 0, "resim": 0, "ghosts": 0, "cueGhosts": 0, "usMean": 0.0, "usMax": 0, "runs": 0, "lagMean": 0.0, "lagMax": 0}
	var lag: Array = [0, 0]   # frames in play, and the ticks the final ones trail the picture, summed
	var got: Array = [[], []]
	var firsts: Array = [{}, {}]   # per peer: tick -> the record of its first run, what the game drew
	var cost: Array = [0, 0, 0]    # microseconds in keep, its runs, the longest
	for k in range(2):
		var sess: NetSession = L.peers[k].session
		sess.presentOut = true
		sess.keepFirstOnly = control
		var fk: Dictionary = firsts[k]
		sess.keepFn = func(S_: SimState, t: int):
			var u0: int = Time.get_ticks_usec()
			var r: Dictionary = NetMoments.keep(S_, t)
			var us: int = Time.get_ticks_usec() - u0
			cost[0] += us
			cost[1] += 1
			cost[2] = maxi(cost[2], us)
			if not fk.has(t):
				fk[t] = r
			return r
	var cap: int = ticks * 4 + 600
	var done: bool = false
	while L.frames < cap and not done:
		L.step(ticks)
		done = true
		for k in range(2):
			var sess: NetSession = L.peers[k].session
			got[k].append_array(sess.takeKept())   # every frame, as the sim host's net_moments takes them
			if sess.frame < ticks:
				lag[0] += 1
				lag[1] += sess.frame - sess.finalTo
				res.lagMax = maxi(res.lagMax, sess.frame - sess.finalTo)
			if L.frames % 2 == 0:
				sess.S.out.feed.clear()   # the game's drain, every second frame
				sess.S.out.fx.clear()
			if L.peers[k].session.frame < ticks or L.peers[k].session.finalTo < ticks:
				done = false
	if not done:
		res.err = "did not confirm %d ticks in %d frames" % [ticks, L.frames]
	for k in range(2):
		var sess: NetSession = L.peers[k].session
		res.rollbacks += sess.rollbacks
		res.resim += sess.resimTicks
		if res.err != "":
			continue
		if got[k].size() != ticks:
			res.err = "peer %d: %d records handed over for %d final ticks" % [k, got[k].size(), ticks]
			continue
		for i in range(ticks):
			var rec: Dictionary = got[k][i]
			if int(rec.t) != i + 1:
				res.err = "peer %d: record %d is tick %d's, not tick %d's" % [k, i, int(rec.t), i + 1]
				break
			var want: String = NetMoments.digest(ref.recs[i])
			var have: String = NetMoments.digest(rec)
			if have != want:
				res.err = "peer %d: tick %d's moments differ from the straight run: %s, not %s" % [k, i + 1, have.left(300), want.left(300)]
				break
		if res.err == "" and SimHash.stateHash(sess.S).gameplay != ref.final:
			res.err = "peer %d: the final state differs from the straight run" % k
		for t in firsts[k]:
			var fr: Dictionary = firsts[k][t]
			if t < ticks and NetMoments.digest(fr) != NetMoments.digest(ref.recs[t]):
				res.ghosts += 1
				if _cues(fr) != _cues(ref.recs[t]):
					res.cueGhosts += 1
	res.runs = cost[1]
	res.lagMean = float(lag[1]) / maxf(1.0, float(lag[0]))
	res.usMean = float(cost[0]) / maxf(1.0, float(cost[1]))
	res.usMax = cost[2]
	L.close()
	return res


## A record's kept events, as one string.
func _cues(rec: Dictionary) -> String:
	return JSON.stringify(rec.fights.map(func(f): return f.cues), "", false, true)
