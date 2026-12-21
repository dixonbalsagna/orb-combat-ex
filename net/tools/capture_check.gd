extends SceneTree
## Tools' two-sided capture (NetLan.capture; docs/net/plans/online-webrtc.md section 4). No socket and no window: a stand-in game host steps
## its match one tick at a time through the link the helper gives it, as SimHost.advance does under the capture hook (lan.tick, then its
## tick count, whether or not the link let the sim run).
##   godot --headless --path . --script res://net/tools/capture_check.gd [-- --negative-control]
## Passes (exit 0) only if, for the host's screen and the joiner's, at p80j and at p200:
##   - the far game is reached and the match runs on both, both fighters played as presses (each side's NetAiDriver answers);
##   - the drawn game rolls back and re-runs ticks: what the capture is for;
##   - the two games agree (checkpoint digests matched, no desync), nothing is saved and no checkpoint hash is kept (no worker thread);
##   - the waits (steps on which the link held the drawn game) are counted and printed, with the re-run ticks: online play keeps the LAN's lead;
## and capture() refuses a side, a profile or a match it can't use (no v2 slots, the sim's own AI, a link already on), making nothing.
## --negative-control: the same rows at the "lan" profile (no delay): nothing rolls back there, so the re-run rows must fail.

const SETUP: Dictionary = {"v2": [true, true], "assists": [[], []], "intro": false, "world": "arena", "horde": false}
const SEED: int = 4242
const STEPS: int = 1200

var fails: int = 0


class Host:
	var S: SimState
	var setup_used: Dictionary = {}
	var lan = null
	var ticks: int = 0

	## One step under the capture hook: SimHost.advance's tick through the link, then its count.
	func step() -> bool:
		var went: bool = lan.tick(SimIntent.new()) if lan != null else false
		ticks += 1
		return went


func ok(c: bool, s: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", s])
	if not c:
		fails += 1


static func _host(ai: bool, setup: Dictionary = SETUP) -> Host:
	var h := Host.new()
	h.S = SimCore.createSim()
	SimCore.newMatch(h.S, SEED, {"p1": ai, "p2": ai}, setup)
	h.setup_used = setup.duplicate(true)
	return h


## One capture: STEPS steps of the drawn game; what happened.
func _run(side: int, profile: String) -> Dictionary:
	var h: Host = _host(false)
	var l: NetLan = NetLan.capture(h, side, profile, SEED)
	if l == null:
		return {"err": NetLan.captureWhy}
	var waits: int = 0
	var began: int = -1
	for i in range(STEPS):
		var went: bool = h.step()
		if l.net != null and l.net.session != null:
			if began < 0:
				began = i
			elif not went:
				waits += 1
	var sess: NetSession = l.net.session if l.net != null else null
	var far: NetSession = l.peer.session if l.peer != null else null
	var r: Dictionary = {"err": "" if sess != null and far != null else "the match never started (%s)" % l.net.hs.failed if l.net != null else "no link"}
	if sess != null and far != null:
		r.frames = sess.frame
		r.resim = sess.resimTicks
		r.waits = waits
		r.began = began
		r.delay = sess.delay
		r.agree = sess.desync.is_empty() and far.desync.is_empty() and sess.checksMatched > 0
		r.drivers = l.net.bot is NetAiDriver and l.peer.bot is NetAiDriver and l.net.bot.answers > 0 and l.peer.bot.answers > 0
		r.quiet = l.saveOff and not sess.hashChecks and sess.hashFinal.is_empty() and l.save("test") == ""
		r.ticks = h.ticks
		sess.close()
		far.close()
	if l.peerS != null:
		SimCore.dispose(l.peerS)
	SimCore.dispose(h.S)
	return r


func _rows(profiles: Array) -> Array:
	var out: Array = []
	for profile in profiles:
		for side in [0, 1]:
			var r: Dictionary = _run(side, profile)
			var who: String = "the host's screen" if side == 0 else "the joiner's screen"
			if r.err != "":
				ok(false, "%s at %s: %s" % [who, profile, r.err])
				out.append(false)
				continue
			ok(r.drivers and r.frames > STEPS / 2 and r.agree and r.quiet,
				"%s at %s: the far game reached and the match played on both by the AI as presses, %d of %d steps ran (delay %d); the two agree; nothing saved, no hash kept (%s %s %s)" % [
				who, profile, r.frames, STEPS, r.delay, r.drivers, r.agree, r.quiet])
			var redrew: bool = r.resim > 0
			ok(redrew, "%s at %s: the drawn game rolled back and re-ran %d ticks; it waited on the link %d steps after the match began at step %d" % [who, profile, r.resim, r.waits, r.began])
			out.append(redrew)
	return out


func _refusals() -> void:
	var bad: Array = []
	var h: Host = _host(false)
	bad.append(["side 2", NetLan.capture(h, 2, "p80j", SEED), h, NetLan.captureWhy])
	h = _host(false)
	bad.append(["an unknown profile", NetLan.capture(h, 0, "p999", SEED), h, NetLan.captureWhy])
	h = _host(false, {"assists": [[], []], "intro": false, "world": "arena", "horde": false})
	bad.append(["no v2 slots", NetLan.capture(h, 0, "p80j", SEED), h, NetLan.captureWhy])
	h = _host(true)
	bad.append(["the sim's own AI", NetLan.capture(h, 0, "p80j", SEED), h, NetLan.captureWhy])
	h = _host(false)
	h.lan = RefCounted.new()
	bad.append(["a link already on", NetLan.capture(h, 0, "p80j", SEED), h, NetLan.captureWhy])
	for b in bad:
		var host: Host = b[2]
		ok(b[1] == null and b[3] != "", "capture() refuses %s and makes nothing (%s)" % [b[0], b[3]])
		SimCore.dispose(host.S)
	var h2: Host = _host(true)
	var none = NetLan.capture(h2, 0, "p80j", SEED)
	ok(none == null and h2.lan == null and NetLan.captureWhy.contains("AI"), "a refused capture leaves the game's link alone and says why")
	SimCore.dispose(h2.S)


func _initialize() -> void:
	var negative: bool = OS.get_cmdline_user_args().has("--negative-control")
	print("Orb Combat EX capture check   Godot %s   %s" % [Engine.get_version_info().string, "negative control" if negative else "the two-sided capture (NetLan.capture)"])
	if negative:
		var redrew: Array = _rows(["lan"])
		var caught: bool = not redrew.has(true)
		fails = 0
		print("%s  negative control: at the lan profile (no delay) nothing rolled back on either screen, so the re-run rows failed (%s)" % ["PASS" if caught else "FAIL", str(redrew)])
		quit(0 if caught else 1)
		return
	_rows(["p80j", "p200"])
	_refusals()
	print("CAPTURE: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
