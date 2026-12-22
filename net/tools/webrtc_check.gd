extends SceneTree
## Online play over the real WebRTC add-on (docs/net/plans/online-webrtc.md, part c). CI ONLY, in the "webrtc" job after the add-on is
## unpacked and imported: two peer connections on one machine open sockets, which on Orb's PC raise the firewall prompt (as enet_check).
##   godot --headless --path . --script res://net/tools/webrtc_check.gd -- --needles=<file> [--delays=10,30,60]
## No address server is asked (NetWebRtc.servers = []): the two games meet on this runner's own addresses, which the codes carry only here
## (NetOnlineCode.localTest). Passes (exit 0) only if:
##   - the add-on is loaded, the host's offer code and the joiner's reply are made, and the two connect within 15 s of the reply's paste.
##     A very first host code that finds no address is tried once more, and the output says so (seen on GitHub's machine, 2026-12-22);
##   - that first connect again in FRESH new processes all connects. How many needed the second try, and how often gathering read
##     complete before any address had arrived, are printed on the line above the verdict, not gated;
##   - packets go both ways through NetWebRtcTransport (a handshake packet and a game packet), and a packet that isn't the game's ends the link;
##   - a match over the link: two NetHosts, one on each side, play 600 ticks and agree tick by tick (no desync, digests matched);
##   - the reply pasted late: after 10 s and after 30 s the two still connect. Each later delay (60 s by default) is measured and printed, with
##     when the joiner's side gave up if it did, and not gated: it is what the fix is planned on;
##   - every peer connection it made is let go once its link is closed: the add-on frees one only with its object, and the game's exit
##     waits on any still alive (the first CI run printed a clean verdict, then never quit until the job's timeout);
##   - nothing it prints holds a code. Every code, ICE user name and password, fingerprint and candidate address it made goes to --needles
##     (a file the job keeps out of its log; opened at the start and written as each is made, so a run that sticks or quits leaves them), and net/tools/log_mask.mjs then looks for them, for any description or candidate line and for
##     any IPv4 address in the whole output, the add-on's included, and fails the job on one.

const MATCH: Dictionary = {"horde": false}   # a one-on-one whatever the data's horde switch
const SEED: int = 4242
const TICKS: int = 600
const OPEN_MS: float = 15000.0     # the most a connection is waited on after the reply's paste
const MAKE_WAIT_MS: float = 15000.0
const GATED_DELAYS: Array = [10, 30]
const FRESH: int = 8               # first connects made in a new process each: a slip that shows at a process's first shows here
const FRESH_MS: float = 45000.0    # the most one of them is waited on, its exit too

var fails: int = 0
var needles: Array = []
var needleFile: FileAccess = null   # --needles: opened at the start, each needle written as it is made (a run that sticks or quits still leaves them)
var opened: Array = []   # every NetOnline made, closed at the end
var made: Array = []     # every peer connection made, held weakly: none may be alive once all are closed


func ok(c: bool, s: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", s])
	if not c:
		fails += 1


static func now() -> float:
	return float(Time.get_ticks_usec()) / 1000.0


## Polls the swaps until done() or ms have passed; the ms waited.
func _pump(ons: Array, ms: float, done: Callable) -> float:
	var t0: float = now()
	while now() - t0 < ms:
		for o in ons:
			o.poll(now())
		if bool(done.call()):
			break
		OS.delay_msec(5)
	return now() - t0


## One needle: kept, and written to the needles file at once.
func _needle(n: String) -> void:
	needles.append(n)
	if needleFile != null:
		needleFile.store_line(n)
		needleFile.flush()


## Every part of a code that must never be printed, to the needles: the code, its ICE user name and password, its fingerprint's first bytes
## and its addresses (an IPv6 one also by its first three groups, as the add-on may write it shortened).
func _keep(code: String) -> void:
	_needle(code)
	var f: Dictionary = NetOnlineCode.decode(code)
	if f.why != "":
		return
	_needle(String(f.ufrag))
	_needle(String(f.pwd))
	var hx: Array = []
	for x in (f.fp as PackedByteArray).slice(0, 8):
		hx.append("%02X" % x)
	_needle(":".join(hx))
	for c in f.cands:
		var a: String = String(c[0])
		_needle(a)
		if a.contains(":"):
			_needle(":".join(a.split(":").slice(0, 3)) + ":")


## A peer connection, held weakly (its owner's rtc.pc, once begun).
func _hold(o: NetOnline) -> void:
	if o.rtc is NetWebRtc and o.rtc.pc != null:
		made.append(weakref(o.rtc.pc))


## A host and a joiner swap codes; the host pastes the reply delayMs after the joiner's is made. What happened, never a code.
func _swap(delayMs: float) -> Dictionary:
	var h := NetOnline.new(NetOnlineCode.OFFER, NetWebRtc.new())
	var j := NetOnline.new(NetOnlineCode.REPLY, NetWebRtc.new())
	opened.append_array([h, j])
	var r: Dictionary = {"h": h, "j": j, "err": "", "open": false, "ms": -1.0, "joinerGaveUp": -1.0}
	h.start(now())
	_hold(h)
	_pump([h], MAKE_WAIT_MS, func() -> bool: return h.state != "making")
	if h.state != "code":
		r.err = "the host's code wasn't made (%s %s)" % [h.state, h.why]
		return r
	_keep(h.code)
	var took: bool = j.takeOffer(h.code, now())
	_hold(j)
	if not took:
		r.err = "the joiner didn't take the host's code (%s)" % j.pasteWhy
		return r
	_pump([h, j], MAKE_WAIT_MS, func() -> bool: return j.state != "making")
	if j.state != "code":
		r.err = "the joiner's reply wasn't made (%s %s)" % [j.state, j.why]
		return r
	_keep(j.code)
	var t0: float = now()
	while now() - t0 < delayMs:
		h.poll(now())
		j.poll(now())
		if r.joinerGaveUp < 0.0 and (j.state == "failed" or j.rtc.failed()):
			r.joinerGaveUp = now() - t0
		OS.delay_msec(5)
	if not h.takeReply(j.code, now()):
		r.err = "the host didn't take the reply (%s)" % h.pasteWhy
		return r
	r.ms = _pump([h, j], OPEN_MS, func() -> bool: return (h.isOpen() and j.isOpen()) or h.state == "failed")
	r.open = h.isOpen() and j.isOpen()
	r.states = "host %s %s, joiner %s %s" % [h.state, h.why, j.state, j.why]
	return r


## This process's first connect, tried once more if the host's code found no address. With it: whether it needed that, and what the
## first host's link saw (net/webrtc.gd atComplete and lateMs).
func _first(quiet: bool) -> Dictionary:
	var r: Dictionary = _swap(0.0)
	var rtc = r.h.rtc
	var retried: bool = String(r.err) == "the host's code wasn't made (failed no_internet)"
	if retried:
		if not quiet:
			print("  note  the first code found no address (%s): trying that first code once more" % r.err)
		r = _swap(0.0)
	r.retried = retried
	r.atComplete = rtc.atComplete
	r.lateMs = rtc.lateMs
	return r


## A new process's only job (--first-only=<file>): the first connect, its result written to the file. It prints nothing of its own,
## so none of its codes can reach the log and no verdict line of its own can be read as the check's.
func _firstOnly(out: String) -> void:
	NetWebRtc.servers = []
	NetOnlineCode.localTest = true
	var r: Dictionary = {"open": false, "retried": false, "atComplete": -1, "lateMs": 0}
	if NetWebRtc.available():
		r = _first(true)
	for o in opened:
		o.close()
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f != null:
		f.store_string("%d %d %d %d" % [int(r.open), int(r.retried), r.atComplete, r.lateMs])
		f.close()
	quit(0)


## The first connect again in FRESH new processes, one after another, and one line on what they saw, so one run answers "how often".
func _freshRuns(base: String) -> void:
	var answered: int = 0
	var connected: int = 0
	var retried: int = 0
	var early: int = 0
	var latest: int = 0
	for i in range(FRESH):
		var out: String = "%s.first%d" % [base, i]
		DirAccess.remove_absolute(out)
		var pid: int = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "res://net/tools/webrtc_check.gd", "--", "--first-only=" + out])
		var t0: float = now()
		while pid > 0 and OS.is_process_running(pid) and now() - t0 < FRESH_MS:
			OS.delay_msec(50)
		if pid > 0 and OS.is_process_running(pid):
			OS.kill(pid)   # this check's own child
		var got: PackedStringArray = FileAccess.get_file_as_string(out).split(" ", false)
		if got.size() != 4:
			continue
		answered += 1
		connected += int(got[0])
		retried += int(got[1])
		early += 1 if int(got[2]) == 0 else 0
		latest = maxi(latest, int(got[3]))
	ok(connected == FRESH, "the first connect in %d new processes: all connected (%d answered, %d connected)" % [FRESH, answered, connected])
	var line: String = "first connect in %d new processes: %d needed a second try; 'complete' was read before any address in %d (the latest address came %d ms after it)" % [FRESH, retried, early, latest]
	print("  note  " + line)
	if OS.has_environment("GITHUB_ACTIONS"):
		print("::notice title=Online first connect::" + line)   # on the run's summary page, without opening the log


## Packets both ways over a connected pair, then a match on two NetHosts over it.
func _overLink(r: Dictionary) -> void:
	var trs: Array = [r.h.transport(), r.j.transport()]
	ok(trs[0] is NetWebRtcTransport and trs[1] is NetWebRtcTransport and trs[0].isOpen() and trs[1].isOpen(), "the link is NetWebRtcTransport on both sides, open")
	var game: Dictionary = {"from": 0, "frame": 5, "ack": 4, "first": 3, "inputs": PackedInt64Array([1, 2]), "chk": [], "ts": 1.0, "echo": 0.5, "age": 0.0, "adv": 0.0}
	trs[0].send(now(), game)
	trs[1].send(now(), {"hs": "ping", "t": 7.0})
	var got: Array = [[], []]
	var t0: float = now()
	while now() - t0 < 5000.0 and (got[0].is_empty() or got[1].is_empty()):
		for k in range(2):
			got[k].append_array(trs[k].receive(now()))
		OS.delay_msec(5)
	ok(got[1].size() == 1 and int(got[1][0].get("frame", -1)) == 5 and got[0].size() == 1 and String(got[0][0].get("hs", "")) == "ping",
		"a game packet reaches the joiner and a handshake packet the host (%d and %d)" % [got[1].size(), got[0].size()])
	var ai: Dictionary = {"p1": false, "p2": false}
	var key: String = NetHandshake.keyOf(SEED, ai, MATCH)
	var hosts: Array = []
	var digests: Array = [[], []]
	for k in range(2):
		var S := SimCore.createSim()
		SimCore.newMatch(S, SEED, ai, MATCH)
		var host := NetHost.new(trs[k], S, k, key, NetDelay.device(1.0), NetBot.new(SEED, k))
		var mine: Array = digests[k]
		mine.resize(TICKS)
		host.configure = func(sess: NetSession) -> void:
			sess.verify = true
			sess.onConfirmed = func(b: int, st, out: String) -> void:
				if b <= TICKS and st != null:
					mine[b - 1] = NetDesync.digest(st) + "|" + out
		hosts.append(host)
	t0 = now()
	while now() - t0 < 60000.0 and not (hosts[0].finished(TICKS) and hosts[1].finished(TICKS)):
		for k in range(2):
			hosts[k].frame(now(), TICKS)
		OS.delay_msec(2)
	var same: bool = true
	for t in range(TICKS):
		if digests[0][t] == null or str(digests[0][t]) != str(digests[1][t]):
			same = false
	var clean: bool = hosts[0].hs.failed == "" and hosts[1].hs.failed == "" and hosts[0].session != null and hosts[1].session != null \
		and hosts[0].session.desync.is_empty() and hosts[1].session.desync.is_empty() and hosts[0].session.checksMatched > 0
	ok(hosts[0].finished(TICKS) and hosts[1].finished(TICKS) and same and clean,
		"a match over the link: two NetHosts play %d ticks in %.1f s and agree tick by tick, digests matched (%s %s %s)" % [TICKS, (now() - t0) / 1000.0, same, clean, hosts[0].finished(TICKS) and hosts[1].finished(TICKS)])
	for host in hosts:
		if host.session != null:
			host.session.close()
	r.h.rtc.ch.put_packet(PackedByteArray([7, 7, 7, 7]))   # not the game's: kind 7
	t0 = now()
	while now() - t0 < 5000.0 and trs[1].isOpen():
		trs[1].receive(now())
		OS.delay_msec(5)
	ok(not trs[1].isOpen() and trs[1].failed != "", "a packet that isn't the game's ends the link on the side that gets it (Legal B5)")


func _initialize() -> void:
	var path: String = ""
	var delays: Array = [10, 30, 60]
	var firstOnly: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--needles="):
			path = a.substr(10)
		elif a.begins_with("--first-only="):
			firstOnly = a.substr(13)
		elif a.begins_with("--delays="):
			delays = Array(a.substr(9).split(",")).map(func(x: String) -> int: return int(x))
	if firstOnly != "":
		_firstOnly(firstOnly)
		return
	print("Orb Combat EX WebRTC check   Godot %s   CI only: two games on this runner over the add-on" % Engine.get_version_info().string)
	if path != "":
		needleFile = FileAccess.open(path, FileAccess.WRITE)   # at once, empty: log_mask.mjs reads it whatever happens next
	NetWebRtc.servers = []            # no address server: the runner's own addresses
	NetOnlineCode.localTest = true    # ... which the codes may carry here only
	ok(NetWebRtc.available(), "the add-on is loaded (WebRTCLibPeerConnection)")
	if fails > 0:
		print("WEBRTC: %d check(s) failed" % fails)
		quit(1)
		return
	var r: Dictionary = _first(false)
	ok(r.err == "" and r.open, "codes swapped and connected %.1f s after the reply's paste (%s%s)" % [r.ms / 1000.0, r.err, r.get("states", "")])
	if r.open:
		_overLink(r)
	for d in delays:
		var late: Dictionary = _swap(float(d) * 1000.0)
		var line: String = "the reply pasted %d s after it was made: %s%s; the joiner's side %s" % [d, "connected in %.1f s" % (late.ms / 1000.0) if late.open else "not connected", (" (" + late.err + ")") if late.err != "" else (" (" + String(late.get("states", "")) + ")"),
			"gave up after %.1f s" % (late.joinerGaveUp / 1000.0) if late.joinerGaveUp >= 0.0 else "never gave up"]
		if GATED_DELAYS.has(d):
			ok(late.err == "" and late.open, line)
		else:
			print("  measured  " + line)
		late.h.close()
		late.j.close()
	for o in opened:
		o.close()
	var alive: int = 0
	for w in made:
		if w.get_ref() != null:
			alive += 1
	ok(not made.is_empty() and alive == 0, "every peer connection is let go once its link is closed (%d of %d still alive; the game's exit waits on any)" % [alive, made.size()])
	if needleFile != null:
		needleFile.close()
	print("  %d needle(s) for the log check" % needles.size())
	_freshRuns(path if path != "" else ProjectSettings.globalize_path("user://webrtc"))
	print("WEBRTC: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
