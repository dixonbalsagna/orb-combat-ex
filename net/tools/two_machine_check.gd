extends SceneTree
## One side of Play online between two separate machines, from source (docs/net/pending/two-machines; Legal RL-556). CI ONLY, started by hand:
## it asks the public address server as a player's game does, so it is never run on Orb's PC.
##   godot --headless --path . --script res://net/tools/two_machine_check.gd -- --side=host|joiner --mine=<file> --theirs=<file> --needles=<file>
## This side's code is written to --mine; the other side's is read from --theirs once the job has put it there. The codes cross by file only.
## No test switch is set: the address server, and only public addresses in a code, as in the game.
## Passes (exit 0) only if this side's code is made, the other's is taken, the two connect, and a match of TICKS ticks runs over the link with no
## desync and at least one matched checksum. It prints no code; everything that must not be printed goes to --needles for net/tools/log_mask.mjs.

const SEED: int = 4242
const MATCH: Dictionary = {"horde": false}
const TICKS: int = 600
const MAKE_WAIT_MS: float = 30000.0
const THEIRS_WAIT_MS: float = 420000.0   # the other machine may start minutes later
const OPEN_MS: float = 60000.0
const MATCH_MS: float = 90000.0
const LINGER_MS: float = 10000.0         # after this side finishes: the other may still be waiting on our last packets

var needleFile: FileAccess = null
var fails: int = 0
var on: NetOnline = null


func ok(c: bool, s: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", s])
	if not c:
		fails += 1


static func now() -> float:
	return float(Time.get_ticks_usec()) / 1000.0


func _needle(n: String) -> void:
	if needleFile != null and n != "":
		needleFile.store_line(n)
		needleFile.flush()


## Every part of a code that must never be printed (as webrtc_check's): the code, its ICE user name and password, its fingerprint's first
## bytes and its addresses.
func _keep(code: String) -> void:
	_needle(code.strip_edges())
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


func _pump(ms: float, done: Callable) -> void:
	var t0: float = now()
	while now() - t0 < ms and not bool(done.call()):
		on.poll(now())
		OS.delay_msec(10)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path + ".part", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(text)
	f.close()
	DirAccess.rename_absolute(path + ".part", path)


func _end(side: String) -> void:
	if on != null:
		on.close()   # the add-on's exit waits on any live peer connection
	if needleFile != null:
		needleFile.close()
	print("TWO MACHINES %s: %d check(s) failed" % [side.to_upper(), fails])
	quit(0 if fails == 0 else 1)


func _initialize() -> void:
	var arg: Dictionary = {"side": "", "mine": "", "theirs": "", "needles": ""}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2 and arg.has(kv[0]):
			arg[kv[0]] = kv[1]
	var side: String = arg.side
	if not ["host", "joiner"].has(side) or arg.mine == "" or arg.theirs == "" or arg.needles == "":
		print("TWO MACHINES: needs --side=host|joiner --mine= --theirs= --needles=")
		quit(2)
		return
	needleFile = FileAccess.open(arg.needles, FileAccess.WRITE)
	print("Orb Combat EX two-machine check, %s side   Godot %s" % [side, Engine.get_version_info().string])
	ok(NetWebRtc.available(), "the add-on is loaded (WebRTCLibPeerConnection)")
	if fails > 0:
		_end(side)
		return
	var host: bool = side == "host"
	on = NetOnline.new(NetOnlineCode.OFFER if host else NetOnlineCode.REPLY, NetWebRtc.new())
	var theirs: String = ""
	if host:
		on.start(now())
		_pump(MAKE_WAIT_MS, func() -> bool: return on.state != "making")
		ok(on.state == "code", "this side's code is made, with an address from the server (%s %s)" % [on.state, on.why])
		if on.state != "code":
			_end(side)
			return
		_keep(on.code)
		_write(arg.mine, on.code)
	_pump(THEIRS_WAIT_MS, func() -> bool: return FileAccess.file_exists(arg.theirs) or on.state == "failed")
	theirs = FileAccess.get_file_as_string(arg.theirs) if FileAccess.file_exists(arg.theirs) else ""
	ok(theirs != "", "the other side's code arrived (%s %s)" % [on.state, on.why])
	if theirs == "":
		_end(side)
		return
	_keep(theirs)
	if host:
		ok(on.takeReply(theirs, now()), "the other side's reply is taken (%s)" % on.pasteWhy)
	else:
		ok(on.takeOffer(theirs, now()), "the other side's code is taken (%s)" % on.pasteWhy)
		_pump(MAKE_WAIT_MS, func() -> bool: return on.state != "making")
		ok(on.state == "code" or on.state == "open", "this side's reply is made (%s %s)" % [on.state, on.why])
		if on.code != "":
			_keep(on.code)
			_write(arg.mine, on.code)
	if fails > 0:
		_end(side)
		return
	var t0: float = now()
	# the joiner's wait is the game's own (NetOnline.REPLY_WAIT_MS): its reply has still to cross to the host
	_pump(OPEN_MS if host else NetOnline.REPLY_WAIT_MS, func() -> bool: return on.isOpen() or on.state == "failed")
	ok(on.isOpen(), "the two machines are connected, %.1f s after %s (%s %s)" % [(now() - t0) / 1000.0, "the reply was taken" if host else "this reply was made", on.state, on.why])
	if on.isOpen():
		_match(0 if host else 1)
	_end(side)


## Frames at the game's own rate, 60 a second, so the two sides' waiting and catching up are a game's, until done() or ms have passed.
func _frames(host: NetHost, ms: float, done: Callable) -> void:
	var t0: float = now()
	var next: float = t0
	while now() - t0 < ms and not bool(done.call()):
		on.poll(now())
		if now() >= next:
			host.frame(now(), TICKS)
			next += 1000.0 / 60.0
		OS.delay_msec(2)


## A match over the link on this side's NetHost; the two sides' checksums cross the link, so a desync shows on both.
func _match(local: int) -> void:
	var ai: Dictionary = {"p1": false, "p2": false}
	var S := SimCore.createSim()
	SimCore.newMatch(S, SEED, ai, MATCH)
	var host := NetHost.new(on.transport(), S, local, NetHandshake.keyOf(SEED, ai, MATCH), NetDelay.device(1.0), NetBot.new(SEED, local))
	var last: Array = [""]
	host.configure = func(sess: NetSession) -> void:
		sess.verify = true
		sess.onConfirmed = func(b: int, st, _out: String) -> void:
			if b == TICKS and st != null:
				last[0] = str(NetDesync.digest(st))
	var t0: float = now()
	_frames(host, MATCH_MS, func() -> bool: return host.finished(TICKS))
	var took: float = (now() - t0) / 1000.0
	_frames(host, LINGER_MS, func() -> bool: return false)
	var s: NetSession = host.session
	ok(host.finished(TICKS), "the match ran %d ticks in %.1f s (%s)" % [TICKS, took, host.hs.failed])
	ok(s != null and s.desync.is_empty() and s.checksMatched > 0, "no desync, and the two sides' checksums matched (%d matched)" % (s.checksMatched if s != null else 0))
	print("  note  the state's digest at tick %d, the same on both sides: %s" % [TICKS, last[0]])
	print("  note  round trip %.0f ms" % host.rttMs())
	if s != null:
		s.close()
