extends SceneTree
## Legal RL-338 where the sockets are: no network address and no join code in the files the CI-only socket checks leave behind.
## It reads:
##   - the ENet peers' Godot logs and out files, user://enet_check/ (enet_check gives each peer process its own --log-file);
##   - Godot's own logs, user://logs/ (this project's last few runs; this run's own log is skipped). In net-4 it runs straight after
##     discovery_check and its control, whose logs hold the engine's lines for the port-taken errors discovery_check provokes.
## A find is an IPv4 address, the IPv6 loopback, an IPv6 link-local or unique-local address, or the join code of either loopback
## address the checks use (127.0.0.1 and 127.0.0.2, NetDiscovery.codeOf). It prints the kind, file and line of each find, never the
## text found. It opens no socket, so it may run anywhere; a data folder without those files gives it nothing to read, which is why
## the CI row asks for a minimum.
##   godot --headless --path . --script res://net/tools/addr_check.gd -- [--need-peers=N] [--need-discovery] [--negative-control]
## --need-peers=N: fail unless at least N peer logs were read (so a peer that wrote no log can't pass it).
## --need-discovery: fail unless a Godot log read holds discovery_check's verdict line and its provoked line.
## --negative-control: write a peer log, a peer out file and a Godot log under user://addr_check_control/, with planted lines carrying
## documentation addresses (RFC 5737, built at run time) and clean lines that look close; check the IPv6 kinds and the join codes in
## memory (a code is never written to a file, RL-338). Passes only if every planted line is found and no clean one is. The folder is
## removed after.

const OWN_LOG: String = "user://logs/godot.log"   # this run's own log (the project's default log path; rotated at each start)
const PROVOKED: String = "  provoked: a second discovery port"
const DISCOVERY: String = "discovery over UDP: the joiner listed"

var _kinds: Array = []   # [kind, RegEx]


func _init() -> void:
	var negative: bool = false
	var needPeers: int = 0
	var needDiscovery: bool = false
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			negative = true
		elif a == "--need-discovery":
			needDiscovery = true
		elif a.begins_with("--need-peers="):
			needPeers = int(a.get_slice("=", 1))
	_build()
	print("Orb Combat EX log address check   Godot %s   %s" % [Engine.get_version_info().string, "negative control" if negative else "peers' and Godot's logs"])
	var ok: bool = _control() if negative else _scan("user://", true, needPeers, needDiscovery)
	quit(0 if ok else 1)


func _build() -> void:
	var octet: String = "(?:25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])"
	_kinds = [
		["an IPv4 address", RegEx.create_from_string("(?<![0-9])(?<![0-9]\\.)(?:%s\\.){3}%s(?![0-9])(?!\\.[0-9])" % [octet, octet])],
		["the IPv6 loopback", RegEx.create_from_string("(?<![0-9A-Za-z:])::1(?![0-9A-Za-z:])")],
		["an IPv6 link-local address", RegEx.create_from_string("(?i)(?<![0-9a-z:])fe80:")],
		["an IPv6 unique-local address", RegEx.create_from_string("(?i)(?<![0-9a-z:])f[cd][0-9a-f]{2}:[0-9a-f]{0,4}:")],
	]
	for addr in ["127.0.0.1", "127.0.0.2"]:
		_kinds.append(["a join code", RegEx.create_from_string("(?<![A-Za-z])%s(?![A-Za-z])" % NetDiscovery.codeOf(addr))])


## The kinds found in one line ([] when it is clean).
func _finds(line: String) -> Array:
	var out: Array = []
	for k in _kinds:
		if k[1].search(line) != null and not out.has(k[0]):
			out.append(k[0])
	return out


## Every file to read under base: [path, shown name, is a peer log, is a Godot log].
func _files(base: String, real: bool) -> Array:
	var out: Array = []
	var peers: String = base.path_join("enet_check")
	var logs: String = base.path_join("logs")
	for f in (DirAccess.get_files_at(peers) if DirAccess.dir_exists_absolute(peers) else PackedStringArray()):
		if f.ends_with(".log") or f.ends_with(".json"):
			out.append([peers.path_join(f), "enet_check/" + f, f.ends_with(".log"), false])
	for f in (DirAccess.get_files_at(logs) if DirAccess.dir_exists_absolute(logs) else PackedStringArray()):
		var p: String = base.path_join("logs").path_join(f)
		if f.ends_with(".log") and not (real and p == OWN_LOG):
			out.append([p, "logs/" + f, false, true])
	return out


## Read every file; print each find (kind, file, line). Returns [finds, lines, peer logs, out files, Godot logs, discovery seen, provoked seen].
func _read(base: String, real: bool, quiet: bool) -> Array:
	var finds: Array = []
	var lines: int = 0
	var peers: int = 0
	var outs: int = 0
	var logs: int = 0
	var sawDiscovery: bool = false
	var sawProvoked: bool = false
	for e in _files(base, real):
		var text: String = FileAccess.get_file_as_string(e[0])
		if e[2]:
			peers += 1
		elif e[3]:
			logs += 1
		else:
			outs += 1
		var n: int = 0
		for line in text.split("\n"):
			n += 1
			lines += 1
			if e[3]:
				sawDiscovery = sawDiscovery or line.contains(DISCOVERY)
				sawProvoked = sawProvoked or line.begins_with(PROVOKED)
			for kind in _finds(line):
				finds.append([kind, e[1], n])
				if not quiet and finds.size() <= 20:
					print("  FOUND  %s in %s, line %d" % [kind, e[1], n])
	return [finds, lines, peers, outs, logs, sawDiscovery, sawProvoked]


func _scan(base: String, real: bool, needPeers: int, needDiscovery: bool) -> bool:
	var r: Array = _read(base, real, false)
	var fails: int = 0
	print("  read %d peer log(s), %d peer out file(s) and %d Godot log(s): %d lines" % [r[2], r[3], r[4], r[1]])
	if r[0].size() > 20:
		print("  ... and %d more find(s)" % (r[0].size() - 20))
	fails += r[0].size()
	if r[2] < needPeers:
		print("  FAIL  %d peer log(s), at least %d asked: enet_check's peers wrote none, or they went elsewhere" % [r[2], needPeers])
		fails += 1
	if needDiscovery:
		print("  discovery_check's lines in a Godot log read: verdict %s, provoked %s" % ["yes" if r[5] else "NO", "yes" if r[6] else "NO"])
		if not (r[5] and r[6]):
			fails += 1
	print("%s  no address and no join code in %d file(s), %d problem(s)" % ["PASS" if fails == 0 else "FAIL", r[2] + r[3] + r[4], fails])
	return fails == 0


## The negative control: planted lines must be found, clean ones not.
func _control() -> bool:
	var base: String = "user://addr_check_control"
	var a1: String = "%d.%d.%d.%d" % [192, 0, 2, 33]     # RFC 5737 documentation addresses, never a real one
	var a2: String = "%d.%d.%d.%d" % [198, 51, 100, 7]
	var a3: String = "%d.%d.%d.%d" % [203, 0, 113, 250]
	var planted: Array = [   # [file, line]
		["enet_check/lan-host-47100-1.log", "ERROR: Couldn't bind %s:47100." % a1],
		["enet_check/lan-host-47100.json", "{\"err\": \"connect to %s:47100 failed\"}" % a2],
		["logs/godot2026-12-02T10.11.12.log", "  provoked: the port at %s was refused." % a3],
	]
	var clean: Array = [
		"Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org",
		"   at: NetSocketPosix::bind (drivers/unix/net_socket_unix.cpp:290)",
		"tick 600 at 12:30:45, build 1.25.3, hash 0x1fe8, version 1.2.3.4.5, a value 300.1.2.3",
		"   at: Face::add_vertex and Dec::fd12 (scene/3d/face.cpp:12)",
		"PASS  2 two-process matches over ENet, 1800 ticks each, 0 failure(s)",
	]
	for d in ["enet_check", "logs"]:
		DirAccess.make_dir_recursive_absolute(base.path_join(d))
	var byFile: Dictionary = {}
	for p in planted:
		byFile[p[0]] = byFile.get(p[0], []) + [p[1]]
	for c in range(clean.size()):
		var f: String = planted[c % planted.size()][0]
		byFile[f] = byFile[f] + [clean[c]]
	for f in byFile:
		var fa := FileAccess.open(base.path_join(f), FileAccess.WRITE)
		fa.store_string("\n".join(byFile[f]) + "\n")
		fa.close()
	var r: Array = _read(base, false, true)
	var found: int = 0
	for p in planted:
		var want: int = byFile[p[0]].find(p[1]) + 1
		for x in r[0]:
			if x[1] == p[0] and x[2] == want and x[0] == "an IPv4 address":
				found += 1
				break
	var flagged: int = r[0].size() - found
	# The IPv6 kinds and the codes, in memory only (a join code is never written to a file).
	var mem: Array = [
		["[::1]:47100", "the IPv6 loopback"],
		["from fe80::1%eth0", "an IPv6 link-local address"],
		["bound fd12:3456::1 here", "an IPv6 unique-local address"],
		["the code is %s." % NetDiscovery.codeOf("127.0.0.1"), "a join code"],
		["(%s)" % NetDiscovery.codeOf("127.0.0.2"), "a join code"],
		["from %s, port 47101" % a1, "an IPv4 address"],
	]
	var memFound: int = 0
	for m in mem:
		if _finds(m[0]).has(m[1]):
			memFound += 1
	var memClean: int = 0
	for c in clean + ["the code is %sS" % NetDiscovery.codeOf("127.0.0.1"), "x" + NetDiscovery.codeOf("127.0.0.2")]:
		if _finds(c).is_empty():
			memClean += 1
	for f in byFile:
		DirAccess.remove_absolute(base.path_join(f))
	for d in ["enet_check", "logs"]:
		DirAccess.remove_absolute(base.path_join(d))
	DirAccess.remove_absolute(base)
	var ok: bool = found == planted.size() and flagged == 0 and memFound == mem.size() and memClean == clean.size() + 2
	print("  planted lines in files found %d of %d; clean lines in files flagged %d; in memory found %d of %d, clean %d of %d" % [found,
		planted.size(), flagged, memFound, mem.size(), memClean, clean.size() + 2])
	if ok:
		print("PASS  negative control: every planted address and code caught, no clean line flagged")
	else:
		print("FAIL  negative control: a planted line was missed or a clean line flagged")
	return ok
