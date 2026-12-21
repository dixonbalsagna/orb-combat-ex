extends SceneTree
## One peer of the ENet two-process check (net/tools/enet_check.gd starts two of these; docs/net/rollback.md section 11).
## It plays a seeded match over ENet on 127.0.0.1 at 60 frames a second of wall time: NetHost (handshake, rollback
## session at the agreed delay, time sync) over NetEnetTransport, with the bots' inputs (NetBot) for its slot. The
## session runs in verify mode, so every confirmed tick's state is at hand: for each it records the cheap digest
## (NetDesync.digest) and the tick's feed and fx digest, and every --hash-every ticks and at the end the full gameplay
## SimHash. It writes them, the handshake and the time sync's figures to --out as JSON, and exits 0 once it has run and
## confirmed --ticks ticks (the match's end: no bot match reaches a KO) and the other peer holds all its inputs.
##   godot --headless --path . --script res://net/tools/enet_peer.gd -- --role=host|join --port=47100 --out=PATH
##     [--seed=1] [--ticks=3600] [--setup=default] [--profile=lan] [--slowdown=1] [--hash-every=60]
##     [--perturb=T] [--hitch=T:F] [--timeout=S] [--start-after=MS] [--redial=1] [--listen-stall=MS] [--slots=N]
## --profile injects a NetLoopback profile's latency, jitter and loss on this peer's outgoing packets (its share of the
## round trip). --perturb=T flips one RNG bit after every run of tick T (a divergent peer: the negative control).
## --hitch=T:F freezes the process for F frames when its session reaches tick T (time sync must recover).
## --listen-stall=MS (the host's): its port is open but nothing answers for MS, as when the host's first frame after listen()
## runs long; the caller's calls queue up meanwhile. --slots=N sets the listener's peer slots (enet_check's one-slot control).
## --join-stall=MS (the joiner's): once it has heard the host, and before the handshake is done, the process stops for MS: its link goes
## unserviced, as a slow PC's does through a big planet's last frame (Orb's LAN test of d0e047ef). --old-timeouts=1 gives this peer's
## ENet link the engine's own limits (NetEnetTransport.oldTimeouts: enet_check's stall control).

const FRAME_MS: float = 1000.0 / 60.0


func _init() -> void:
	var o := {"role": "", "port": 47100, "out": "", "seed": 1, "ticks": 3600, "setup": "default", "profile": "lan", "slowdown": 1.0,
		"hashEvery": 60, "perturb": -1, "hitchAt": -1, "hitchFrames": 0, "timeout": 0.0, "startAfter": 0, "redial": false, "pauseAt": -1, "pauseMs": 0.0, "listenStall": 0, "slots": 0, "joinStall": 0, "oldTimeouts": false}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"role": o.role = kv[1]
			"port": o.port = int(kv[1])
			"out": o.out = kv[1]
			"seed": o.seed = int(kv[1])
			"ticks": o.ticks = int(kv[1])
			"setup": o.setup = kv[1]
			"profile": o.profile = kv[1]
			"slowdown": o.slowdown = float(kv[1])
			"hash-every": o.hashEvery = maxi(1, int(kv[1]))
			"perturb": o.perturb = int(kv[1])
			"hitch":
				var p: PackedStringArray = kv[1].split(":")
				o.hitchAt = int(p[0])
				o.hitchFrames = int(p[1]) if p.size() > 1 else 30
			"timeout": o.timeout = float(kv[1])
			"start-after": o.startAfter = int(kv[1])
			"redial": o.redial = true
			"listen-stall": o.listenStall = int(kv[1])
			"slots": o.slots = int(kv[1])
			"join-stall": o.joinStall = int(kv[1])
			"old-timeouts": o.oldTimeouts = kv[1] == "1"
			"pause":
				var q: PackedStringArray = kv[1].split(":")
				o.pauseAt = int(q[0])
				o.pauseMs = float(q[1]) if q.size() > 1 else 40000.0
	quit(_run(o))


func _run(o: Dictionary) -> int:
	if o.role != "host" and o.role != "join" or o.out == "":
		push_error("enet_peer: --role=host|join and --out are required")
		return 2
	var slot: int = 0 if o.role == "host" else 1
	if o.setup == "trial":   # Orb's trial switches in this peer, as enet_check's straight run has them
		var why: String = NetTrial.apply(true)
		if why != "":
			push_error("enet_peer: " + why)
			return 2
		NetBot.trial = true
	var setup: Dictionary = NetStraight.setupNamed(o.setup)   # as enet_check's straight run plays it: a one-on-one unless the setup names "horde"
	var ai := {"p1": false, "p2": false}
	var S := SimCore.createSim()
	SimCore.newMatch(S, o.seed, ai, setup)
	var key: String = NetHandshake.keyOf(o.seed, ai, setup)   # before listen(), as NetLan._open does: the first call reads and hashes the data (1.6 s on the main PC), and an open port that isn't serviced leaves calls unanswered
	if o.slots > 0:
		NetEnetTransport.listenSlots = o.slots
	NetEnetTransport.oldTimeouts = o.oldTimeouts
	if o.startAfter > 0:
		OS.delay_msec(o.startAfter)   # --late-host: the other peer has been calling all this while
	var tr: NetEnetTransport = NetEnetTransport.listen("127.0.0.1", o.port) if slot == 0 else NetEnetTransport.dial("127.0.0.1", o.port)
	if slot == 0 and o.listenStall > 0:
		OS.delay_msec(o.listenStall)   # --listen-stall: the port is open and nothing services it yet
	var prof: Dictionary = NetLoopback.PROFILES[o.profile]
	var skew: float = float(prof.get("skew", 0.5))
	var oneWay: float = float(prof.ping) * (skew if slot == 0 else 1.0 - skew)
	if float(prof.ping) > 0.0 or float(prof.loss) > 0.0:
		tr.impair(oneWay, float(prof.jitter), float(prof.loss), (o.seed * 7919 + slot * 104729 + 11) & 0xFFFFFFFF)
	var host := NetHost.new(tr, S, slot, key, NetDelay.device(o.slowdown), NetBot.new(o.seed, slot))
	var res := {"role": o.role, "slot": slot, "profile": o.profile, "seed": o.seed, "ticks": o.ticks, "slowdown": o.slowdown,
		"err": "", "digests": [], "hashes": {}, "final": "", "desync": -1, "calls": 0}
	var digests: Array = []
	digests.resize(o.ticks)
	host.configure = func(sess: NetSession) -> void:
		sess.verify = true
		sess.matchInfo = {"seed": o.seed, "setup": setup, "ai": ai}
		if o.perturb >= 0:
			var pt: int = o.perturb
			sess.perturb = func(S_: SimState, t: int) -> void:
				if t == pt:
					S_.rng.a ^= 1
		sess.onConfirmed = func(b: int, st, out: String) -> void:
			if b > o.ticks:
				return
			if st == null:
				if res.err == "":
					res.err = "no state for confirmed tick %d" % b
				return
			digests[b - 1] = NetDesync.digest(st) + "|" + out
			if b % o.hashEvery == 0 or b == o.ticks:
				res.hashes[str(b)] = SimHash.stateHash(st).gameplay
	var t0: int = Time.get_ticks_usec()
	var limit: float = o.timeout * 1000.0 if o.timeout > 0.0 else float(o.ticks) * FRAME_MS * 4.0 + 30000.0
	var n: int = 0
	var lingerTo: float = -1.0
	var hitched: bool = false
	var adv: Array = []
	var frameUs := PackedInt32Array()
	var dialAt: float = 0.0
	var calls: int = 0   # --redial: the calls made again (for a timeout's message)
	var pausedAt: float = -1.0
	var stalled: bool = false
	while true:
		var now: float = float(Time.get_ticks_usec() - t0) / 1000.0
		if o.redial and host.session == null and not tr.connected() and now - dialAt >= NetLan.REDIAL_MS:   # as NetLan does
			dialAt = now
			tr.redial("127.0.0.1", o.port)
			calls += 1
		var f0: int = Time.get_ticks_usec()
		if o.pauseAt >= 0 and host.session != null and host.session.frame >= o.pauseAt and pausedAt < 0.0:
			pausedAt = now
		if pausedAt >= 0.0 and now - pausedAt < o.pauseMs:
			host.idle(now)   # the game's pause: NetLan.idle
			OS.delay_msec(16)
			continue
		host.frame(now, o.ticks)
		if o.joinStall > 0 and not stalled and slot == 1 and host.session == null and host.hs.heardAt >= 0.0:
			stalled = true
			OS.delay_msec(o.joinStall)   # --join-stall: the link unserviced, as through a big planet's last frame on a slow PC
		if host.session != null:
			frameUs.append(Time.get_ticks_usec() - f0)
			if not hitched and o.hitchAt >= 0 and host.session.frame >= o.hitchAt:
				hitched = true
				host.stallFrames = o.hitchFrames
			if host.frames % 15 == 0:   # the system clock is shared by both processes: enet_check measures the true lead
				adv.append([int(Time.get_unix_time_from_system() * 1000.0), host.session.frame, snappedf(host.sync.current, 0.01)])
		if host.hs.failed != "":
			res.err = "handshake: " + host.hs.failed
			break
		if tr.failed != "":
			res.err = tr.failed
			break
		if host.finished(o.ticks):
			if lingerTo < 0.0:
				lingerTo = now + 1500.0   # keep answering, so the other peer hears our acknowledgements
			elif now >= lingerTo or not tr.isOpen():
				break
		elif not tr.isOpen():
			res.err = "the other peer disconnected at tick %d" % (host.session.frame if host.session != null else -1)
			break
		if now > limit:
			res.err = "timed out after %.0f s at tick %s%s" % [now / 1000.0, str(host.session.frame) if host.session != null else "(handshake)", " (%d calls again, the last at %.0f s; connected %s)" % [calls, dialAt / 1000.0, str(tr.connected())] if o.redial else ""]
			break
		n += 1
		var after: float = float(Time.get_ticks_usec() - t0) / 1000.0
		var due: float = float(n) * FRAME_MS
		if due > after:
			OS.delay_usec(int((due - after) * 1000.0))
		elif after - due > 100.0:
			n = int(after / FRAME_MS)   # far behind: drop the schedule rather than run a burst
	var sess: NetSession = host.session
	if sess != null:
		if res.err == "" and sess.finalTo >= o.ticks:
			res.final = SimHash.stateHash(sess.S).gameplay
		res.desync = int(sess.desync.get("tick", -1))
		var fu: Array = Array(frameUs)
		fu.sort()
		res.merge({"delay": host.hs.delay, "mine": int(host.hs.mine.get("delay", -1)), "theirs": host.hs.theirs,
			"hsRttMedian": float(host.hs.mine.get("medianMs", -1.0)), "hsSamples": host.hs.rtts.size(), "hsMs": host.hs.doneAt,
			"playRttMedian": host.rttMs(), "rttSamples": host.rttAll, "frames": host.frames, "waits": host.waits,
			"syncDecisions": host.sync.decisions, "stalls": sess.stalls, "rollbacks": sess.rollbacks, "resim": sess.resimTicks,
			"maxDepth": sess.maxDepth, "mispredicted": sess.mispredicted, "checksMatched": sess.checksMatched,
			"pktOut": tr.pktOut, "pktIn": tr.pktIn, "bytesOut": tr.bytesOut, "bytesIn": tr.bytesIn,
			"lost": tr.lag.lost if tr.lag != null else 0, "wallS": float(Time.get_ticks_usec() - t0) / 1e6,
			"frameP50Ms": float(fu[fu.size() / 2]) / 1000.0 if not fu.is_empty() else 0.0,
			"frameP99Ms": float(fu[int(fu.size() * 0.99)]) / 1000.0 if not fu.is_empty() else 0.0, "adv": adv})
	res.digests = digests
	res.calls = calls
	host.close()
	SimCore.dispose(S)
	var fo := FileAccess.open(o.out, FileAccess.WRITE)
	if fo == null:
		push_error("enet_peer: cannot write %s" % o.out)
		return 2
	fo.store_string(JSON.stringify(res))
	fo.close()
	return 0 if res.err == "" else 1
