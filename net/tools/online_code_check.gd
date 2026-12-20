extends SceneTree
## The online codes (net/online_code.gd; docs/net/plans/online-webrtc.md section 2; Legal's online terms B3 to B5). No sockets, no add-on.
##   godot --headless --path . --script res://net/tools/online_code_check.gd [-- --negative-control]
## Passes (exit 0) only if:
##   - round trips: offers and replies, one to four candidates, IPv4 and IPv6, both mids and every setup give back their fields; the letters
##     are Crockford's base32, and an offer with one IPv4 address and the shortest password is at most 110 letters;
##   - a paste reads the same in lower case, in groups, with dashes and line breaks, and with O, I and L for 0, 1 and 1; its tag doesn't change;
##   - every one-letter change, a letter dropped or added, a text past the size limits and foreign characters are refused as code_bad;
##   - a code with a good check that is wrong inside is refused: a home, loopback, carrier, link-local, multicast or IPv4-in-IPv6 address,
##     port 0, no candidates, a repeated candidate, an unknown mid or setup, an offer that isn't actpass, a reply that is, padding that isn't zero;
##   - another version is "version"; the other kind is "code_kind";
##   - from a description like the add-on's: only UDP candidates of component 1 with public addresses go in, without their related address,
##     IPv4 first; none is "no_internet"; candidate lines that came on their own count; the rebuilt description has the fields and no home
##     address, and making a code from it gives the same code;
##   - 3,000 random pastes and 3,000 mutated codes: nothing crashes, and none is read as a code.
## --negative-control breaks it three ways, and each must be caught: the check skipped, home addresses let through, host candidates on the
## home network carried.
## Addresses here are documentation ones (203.0.113.0/24, 2001:db8::/32) and the project's home-network stand-in 192.168.1.20 (Legal RL-338).

const PWD: String = "abcdefghijklmnopqrstuv"   # 22 characters, the least ICE allows
const V4: Array = ["203.0.113.5", 52000]
const V6: Array = ["2001:db8:0:0:0:0:0:5", 52001]

var fails: int = 0
var checks: int = 0


func ok(c: bool, s: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + s)


static func fp(n: int) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(("fingerprint %d" % n).to_ascii_buffer())
	return h.finish()


static func fields(kind: int, cands: Array, mid: String = "0", setup: String = "", of: int = 0, pwd: String = PWD) -> Dictionary:
	return {"kind": kind, "mid": mid, "setup": setup if setup != "" else ("actpass" if kind == NetOnlineCode.OFFER else "active"), "ufrag": "Ab3d", "pwd": pwd,
		"fp": fp(1), "cands": cands, "of": of}


static func same(f: Dictionary, g: Dictionary) -> bool:
	for k in ["kind", "mid", "setup", "ufrag", "pwd", "fp", "cands"]:
		if not g.has(k) or str(f[k]) != str(g[k]):
			return false
	return int(f.kind) == NetOnlineCode.OFFER or int(f.of) == int(g.of)


## A code with a good check, built bit by bit from o, which may hold what the game would never write: v, kind, mid, setup, n (the count
## written), of, ufrag, pwd, fp, cands ([family, bytes, port] each), padOnes (the padding's bits set), extra (whole letters of 1 bits after).
static func raw(o: Dictionary) -> String:
	var kind: int = int(o.get("kind", 0))
	var cs: Array = o.get("cands", [[0, PackedByteArray([203, 0, 113, 5]), 52000]])
	var p := NetOnlineCode.Bits.new()
	p.put(int(o.get("v", NetOnlineCode.VERSION)), 8)
	p.put(kind, 1)
	p.put(int(o.get("mid", 0)), 2)
	p.put(int(o.get("setup", 0 if kind == NetOnlineCode.OFFER else 1)), 2)
	p.put(int(o.get("n", cs.size())), 3)
	if kind == NetOnlineCode.REPLY:
		p.put(int(o.get("of", 7)), 16)
	var uf: String = String(o.get("ufrag", "Ab3d"))
	p.put(uf.length() - NetOnlineCode.UFRAG_MIN, 5)
	for c in uf:
		p.put(NetOnlineCode.ICE_CHARS.find(c), 6)
	var pw: String = String(o.get("pwd", PWD))
	p.put(pw.length() - NetOnlineCode.PWD_MIN, 6)
	for c in pw:
		p.put(NetOnlineCode.ICE_CHARS.find(c), 6)
	p.putBytes(o.get("fp", fp(1)))
	for c in cs:
		p.put(int(c[0]), 1)
		p.putBytes(c[1])
		p.put(int(c[2]), 16)
	while (NetOnlineCode.CHECK_BITS + p.b.size()) % 5 != 0:
		p.put(1 if o.get("padOnes", false) else 0, 1)
	for i in range(int(o.get("extra", 0)) * 5):
		p.put(1, 1)
	var all := NetOnlineCode.Bits.new()
	all.put(NetOnlineCode._check(p.b), NetOnlineCode.CHECK_BITS)
	all.b.append_array(p.b)
	var out: String = ""
	while all.left() > 0:
		out += NetOnlineCode.ALPHABET[all.take(5)]
	return out


## The padding bits a crafted code with these candidates has.
static func padOf(o: Dictionary) -> int:
	var base: String = raw(o)
	return base.length() * 5 - (NetOnlineCode.CHECK_BITS + 16 + (16 if int(o.get("kind", 0)) == NetOnlineCode.REPLY else 0) + 5 + 6 * String(o.get("ufrag", "Ab3d")).length() + 6 \
		+ 6 * String(o.get("pwd", PWD)).length() + 256 + 49 * (o.get("cands", [[0]]) as Array).size())


const SDP: String = "v=0\r\no=rtc 4120552870 0 IN IP4 127.0.0.1\r\ns=-\r\nt=0 0\r\na=group:BUNDLE 0\r\na=msid-semantic:WMS *\r\na=setup:actpass\r\n" \
	+ "a=ice-ufrag:Ab3d\r\na=ice-pwd:abcdefghijklmnopqrstuv\r\na=ice-options:ice2,trickle\r\n" \
	+ "a=fingerprint:sha-256 %s\r\n" \
	+ "m=application 9 UDP/DTLS/SCTP webrtc-datachannel\r\nc=IN IP4 0.0.0.0\r\na=mid:0\r\na=sendrecv\r\na=sctp-port:5000\r\na=max-message-size:262144\r\n" \
	+ "a=candidate:1 1 UDP 2122317823 192.168.1.20 52000 typ host\r\n" \
	+ "a=candidate:2 1 UDP 1686052607 203.0.113.5 52000 typ srflx raddr 192.168.1.20 rport 52000\r\n" \
	+ "a=candidate:3 1 TCP 1010827775 203.0.113.6 9 typ srflx raddr 192.168.1.20 rport 9\r\n" \
	+ "a=candidate:4 2 UDP 1686052606 203.0.113.7 52010 typ srflx raddr 192.168.1.20 rport 52010\r\n" \
	+ "a=candidate:5 1 UDP 1686052351 2001:db8::5 52001 typ srflx raddr 2001:db8::5 rport 52001\r\n" \
	+ "a=candidate:6 1 UDP 2122252543 2001:db8::7 52002 typ host\r\n" \
	+ "a=end-of-candidates\r\n"


static func sdp() -> String:
	var hexes: Array = []
	for x in fp(1):
		hexes.append("%02X" % x)
	return SDP % ":".join(hexes)


## Codes made from every one-letter change of a good offer that read as a code (0 when the check does its work).
func mutationsRead(code: String) -> int:
	var read: int = 0
	for i in range(code.length()):
		for a in NetOnlineCode.ALPHABET:
			if a == code[i]:
				continue
			if NetOnlineCode.decode(code.substr(0, i) + a + code.substr(i + 1)).why == "":
				read += 1
	return read


## Whether a code with a good check and a home-network address reads as a code (false when home addresses are refused).
func homeReads() -> bool:
	return NetOnlineCode.decode(raw({"cands": [[0, PackedByteArray([192, 168, 1, 20]), 52000]]})).why == ""


## Whether a code made from the description carries the home-network stand-in (false when host candidates on it are left out).
func homeCarried() -> bool:
	var m: Dictionary = NetOnlineCode.fromSdp(NetOnlineCode.OFFER, sdp())
	if m.why != "":
		return false
	var was: String = NetOnlineCode.testBreak
	NetOnlineCode.testBreak = "local"   # read it whatever it carries
	var cands: Array = NetOnlineCode.decode(m.code).get("cands", [])
	NetOnlineCode.testBreak = was
	for c in cands:
		if String(c[0]) == "192.168.1.20":
			return true
	return false


func roundTrips() -> void:
	var rows: Array = [
		fields(NetOnlineCode.OFFER, [V4]),
		fields(NetOnlineCode.OFFER, [V4, V6], "data"),
		fields(NetOnlineCode.OFFER, [V6]),
		fields(NetOnlineCode.REPLY, [V4], "0", "active", 0x1234),
		fields(NetOnlineCode.REPLY, [V4, V6, ["203.0.113.9", 1], ["2001:db8:ffff:0:0:0:0:1", 65535]], "data", "passive", 0xFFFF, "a+b/" + PWD + "XYZ0123456789"),
	]
	var lens: Array = []
	for f in rows:
		var code: String = NetOnlineCode.encode(f)
		var g: Dictionary = NetOnlineCode.read(code, int(f.kind))
		var letters: bool = code != ""
		for c in code:
			letters = letters and NetOnlineCode.ALPHABET.contains(c)
		ok(g.why == "" and same(f, g) and letters, "round trip: %s with %d candidate(s), mid %s, %s: fields back (%s)" % ["offer" if f.kind == NetOnlineCode.OFFER else "reply", (f.cands as Array).size(), f.mid, f.setup, g.why])
		lens.append(code.length())
	ok(int(lens[0]) <= 110, "an offer with one IPv4 address is at most 110 letters (%d)" % int(lens[0]))
	print("  letters: offer IPv4 %d, offer IPv4 and IPv6 %d, offer IPv6 %d, reply IPv4 %d, reply with four %d" % lens)
	ok(NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [])) == "" and NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [V4, V4, V4, V4, V4])) == "" and NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [["203.0.113.5", 0]])) == "" \
		and NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [V4], "audio")) == "" and NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [V4], "0", "", 0, "short")) == "" and NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [["example.org", 1]])) == "",
		"encode refuses what it can't carry: no candidate, five, port 0, an unknown mid, a short password, a name for an address")


func pastes() -> void:
	var code: String = NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [V4, V6]))
	var f: Dictionary = NetOnlineCode.decode(code)
	var groups: Array = []
	for i in range(0, code.length(), 5):
		groups.append(code.substr(i, 5))
	var forms: Array = [code.to_lower(), " ".join(groups), "-".join(groups), "\n".join(groups) + "\n", "  " + code + "\t",
		code.replace("0", "O").replace("1", "I"), code.replace("1", "l").to_lower()]
	for t in forms:
		ok(same(f, NetOnlineCode.decode(t)) and NetOnlineCode.tagOf(t) == NetOnlineCode.tagOf(code), "a paste reads the same however it's written: %s" % ("lower case" if t == forms[0] else "a written form %d" % forms.find(t)))
	ok(NetOnlineCode.tagOf(code) != NetOnlineCode.tagOf(NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [V4]))), "two offers have different tags")


func refusals() -> void:
	var code: String = NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [V4]))
	var n: int = mutationsRead(code)
	ok(n == 0, "every one-letter change is refused (%d of %d read as a code)" % [n, code.length() * 31])
	var bad: Array = ["", "hello", code.substr(1), code.substr(0, code.length() - 1), code + "0", code + "Z", code.substr(0, 50) + "U" + code.substr(51),
		code.substr(0, 50) + "!" + code.substr(51), code.substr(0, 50) + "é" + code.substr(51), "0".repeat(201), " ".repeat(350) + code, code + code,
		"https://example.org/" + code]
	for t in bad:
		ok(NetOnlineCode.decode(t).why == "code_bad", "refused as code_bad: %s" % ["empty", "a word", "first letter gone", "last letter gone", "a 0 added",
			"a Z added", "a U in it", "a ! in it", "an accented letter in it", "201 letters", "past 400 characters", "two codes", "a link"][bad.find(t)])
	ok(NetOnlineCode.decode(null).why == "code_bad" and NetOnlineCode.decode(12345).why == "code_bad" and NetOnlineCode.decode(["x"]).why == "code_bad", "refused as code_bad: not text")
	var o4: PackedByteArray = PackedByteArray([203, 0, 113, 5])
	var inside: Array = [
		["192.168.1.20", {"cands": [[0, PackedByteArray([192, 168, 1, 20]), 52000]]}],
		["10.0.0.1", {"cands": [[0, PackedByteArray([10, 0, 0, 1]), 52000]]}],
		["172.16.0.1", {"cands": [[0, PackedByteArray([172, 16, 0, 1]), 52000]]}],
		["127.0.0.1", {"cands": [[0, PackedByteArray([127, 0, 0, 1]), 52000]]}],
		["100.64.0.1 (carrier)", {"cands": [[0, PackedByteArray([100, 64, 0, 1]), 52000]]}],
		["169.254.1.1", {"cands": [[0, PackedByteArray([169, 254, 1, 1]), 52000]]}],
		["0.0.0.0", {"cands": [[0, PackedByteArray([0, 0, 0, 0]), 52000]]}],
		["239.1.1.1", {"cands": [[0, PackedByteArray([239, 1, 1, 1]), 52000]]}],
		["255.255.255.255", {"cands": [[0, PackedByteArray([255, 255, 255, 255]), 52000]]}],
		["::1", {"cands": [[1, NetOnlineCode.addrBytes("::1"), 52000]]}],
		["::", {"cands": [[1, NetOnlineCode.addrBytes("::"), 52000]]}],
		["fe80::1", {"cands": [[1, NetOnlineCode.addrBytes("fe80::1"), 52000]]}],
		["fd00::1", {"cands": [[1, NetOnlineCode.addrBytes("fd00::1"), 52000]]}],
		["ff02::1", {"cands": [[1, NetOnlineCode.addrBytes("ff02::1"), 52000]]}],
		["::ffff:203.0.113.5", {"cands": [[1, PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 255, 255, 203, 0, 113, 5]), 52000]]}],
		["port 0", {"cands": [[0, o4, 0]]}],
		["no candidates", {"cands": [], "n": 0}],
		["a count past the candidates", {"n": 2}],
		["five candidates", {"cands": [[0, o4, 1], [0, o4, 2], [0, o4, 3], [0, o4, 4], [0, o4, 5]], "n": 5}],
		["a repeated candidate", {"cands": [[0, o4, 52000], [0, o4, 52000]]}],
		["an unknown mid", {"mid": 3}],
		["an unknown setup", {"setup": 3}],
		["an offer that isn't actpass", {"setup": 1}],
		["a reply that is actpass", {"kind": 1, "setup": 0}],
		["padding that isn't zero", {"padOnes": true}],
		["a whole letter after the end", {"extra": 1}],
	]
	ok(padOf({}) > 0, "the crafted offer has padding to set (%d bits)" % padOf({}))
	ok(NetOnlineCode.decode(raw({})).why == "" and NetOnlineCode.decode(raw({"kind": 1})).why == "", "a crafted code that is right reads (so the rows below test what they say)")
	for r in inside:
		ok(NetOnlineCode.decode(raw(r[1])).why == "code_bad", "a code with a good check refused for what's inside: %s" % r[0])
	ok(NetOnlineCode.decode(raw({"v": NetOnlineCode.VERSION + 1})).why == "version" and NetOnlineCode.decode(raw({"v": 0})).why == "version", "another version is \"version\"")
	var offer: String = NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [V4]))
	var reply: String = NetOnlineCode.encode(fields(NetOnlineCode.REPLY, [V4], "0", "active", NetOnlineCode.tagOf(offer)))
	ok(NetOnlineCode.read(offer, NetOnlineCode.REPLY).why == "code_kind" and NetOnlineCode.read(reply, NetOnlineCode.OFFER).why == "code_kind" and NetOnlineCode.read(offer, NetOnlineCode.OFFER).why == "" and NetOnlineCode.read(reply, NetOnlineCode.REPLY).why == "",
		"the other kind is \"code_kind\"; the right kind reads")
	ok(int(NetOnlineCode.read(reply, NetOnlineCode.REPLY).of) == NetOnlineCode.tagOf(offer), "a reply carries its offer's tag")


func descriptions() -> void:
	var m: Dictionary = NetOnlineCode.fromSdp(NetOnlineCode.OFFER, sdp())
	var f: Dictionary = NetOnlineCode.decode(m.get("code", ""))
	var want: Array = [V4, ["2001:db8:0:0:0:0:0:5", 52001], ["2001:db8:0:0:0:0:0:7", 52002]]
	ok(m.why == "" and f.why == "" and str(f.cands) == str(want) and f.mid == "0" and f.setup == "actpass" and f.ufrag == "Ab3d" and f.pwd == PWD and f.fp == fp(1),
		"from a description like the add-on's: the UDP component-1 candidates with public addresses, IPv4 first, and the fields (%s)" % str(f.get("cands")))
	var none: String = sdp().replace("203.0.113.5 52000 typ srflx", "192.168.1.21 52000 typ srflx").replace("2001:db8::5", "fd00::5").replace("2001:db8::7", "fe80::7")
	ok(NetOnlineCode.fromSdp(NetOnlineCode.OFFER, none).why == "no_internet", "a description with no public address is \"no_internet\"")
	var bare: String = ""
	for l in sdp().split("\r\n"):
		if not l.begins_with("a=candidate"):
			bare += l + "\r\n"
	var more: Dictionary = NetOnlineCode.fromSdp(NetOnlineCode.OFFER, bare, ["candidate:2 1 UDP 1686052607 203.0.113.5 52000 typ srflx raddr 192.168.1.20 rport 52000", "a=candidate:1 1 UDP 2122317823 192.168.1.20 52000 typ host"])
	ok(more.why == "" and str(NetOnlineCode.decode(more.code).cands) == str([V4]), "candidate lines that came on their own count, with or without a=")
	var longPwd: String = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+/abcdefghijklmnopqrstu"   # 85, the most
	var six: Array = [["2001:db8:0:0:0:0:0:11", 1], ["2001:db8:0:0:0:0:0:12", 2], ["2001:db8:0:0:0:0:0:13", 3], ["2001:db8:0:0:0:0:0:14", 4]]
	var tooLong: Dictionary = fields(NetOnlineCode.REPLY, six, "0", "active", 1, longPwd)
	tooLong.ufrag = "abcdefghijklmnopqrstuvwxyzABCDEFG"   # 33
	ok(NetOnlineCode.encode(tooLong) == "", "encode refuses a code past %d letters (a long password and four IPv6 addresses)" % NetOnlineCode.MAX_LETTERS)
	ok(NetOnlineCode.fromSdp(NetOnlineCode.OFFER, sdp().replace("a=ice-ufrag:Ab3d", "a=ice-ufrag:" + String(tooLong.ufrag)).replace("a=ice-pwd:" + PWD, "a=ice-pwd:" + longPwd)).why == "sdp",
		"credentials too long for any code (33 and 85) are \"sdp\", not a code that can't be read")
	var many: String = sdp().replace("a=ice-ufrag:Ab3d", "a=ice-ufrag:abcdefghijklmnop").replace("a=ice-pwd:" + PWD, "a=ice-pwd:" + longPwd.substr(0, 40))   # 16 and 40
	for c in six:
		many = many.replace("a=end-of-candidates", "a=candidate:9 1 UDP 1 %s %d typ srflx raddr :: rport 0\r\na=end-of-candidates" % [String(c[0]).replace(":0:0:0:0:", "::"), int(c[1])])
	var fit: Dictionary = NetOnlineCode.fromSdp(NetOnlineCode.OFFER, many)
	var fitCands: Array = NetOnlineCode.decode(fit.get("code", "")).get("cands", [])
	ok(fit.why == "" and String(fit.code).length() <= NetOnlineCode.MAX_LETTERS and fitCands.size() >= 1 and str(fitCands[0]) == str(V4),
		"a description with longer credentials (16 and 40) and seven public addresses makes a code that fits (%d letters, %d candidates, IPv4 kept)" % [String(fit.get("code", "")).length(), fitCands.size()])
	ok(NetOnlineCode.fromSdp(NetOnlineCode.OFFER, sdp().replace("sha-256", "sha-1")).why == "sdp" and NetOnlineCode.fromSdp(NetOnlineCode.OFFER, sdp().replace("a=mid:0", "a=mid:video")).why == "sdp",
		"a description this format can't carry is \"sdp\" (another fingerprint, another mid)")
	var rebuilt: String = NetOnlineCode.toSdp(f)
	var lines: PackedStringArray = rebuilt.split("\r\n")
	ok(rebuilt.ends_with("\r\n") and not rebuilt.replace("\r\n", "").contains("\n") and lines.has("a=ice-ufrag:Ab3d") and lines.has("a=ice-pwd:" + PWD) and lines.has("a=mid:0") \
		and lines.has("a=setup:actpass") and lines.has("a=candidate:1 1 UDP %d 203.0.113.5 52000 typ srflx raddr 0.0.0.0 rport 0" % ((100 << 24) | (65535 << 8) | 255)) \
		and lines.has("a=end-of-candidates") and not rebuilt.contains("192.168"),
		"the rebuilt description has the fields, related addresses of 0.0.0.0 and ::, CR LF lines and no home address")
	ok(NetOnlineCode.fromSdp(NetOnlineCode.OFFER, rebuilt).get("code", "") == m.code, "a code made from the rebuilt description is the same code")
	var r: Dictionary = NetOnlineCode.decode(NetOnlineCode.encode(fields(NetOnlineCode.REPLY, [V4, V6], "data", "passive", 99)))
	var rr: Dictionary = NetOnlineCode.fromSdp(NetOnlineCode.REPLY, NetOnlineCode.toSdp(r), [], 99)
	ok(rr.why == "" and same(r, NetOnlineCode.decode(rr.code)), "a reply's rebuilt description makes the same reply")


func fuzz() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261220
	var junk: String = NetOnlineCode.ALPHABET + NetOnlineCode.ALPHABET.to_lower() + "OIL -\n\tU!#é/+=:."
	var read: int = 0
	for i in range(3000):
		var n: int = rng.randi_range(0, 450) if i % 3 == 0 else rng.randi_range(NetOnlineCode.MIN_LETTERS, NetOnlineCode.MAX_LETTERS)
		var t: String = ""
		var from: String = junk if i % 2 == 0 else NetOnlineCode.ALPHABET
		for k in range(n):
			t += from[rng.randi_range(0, from.length() - 1)]
		if NetOnlineCode.decode(t).why == "":
			read += 1
	ok(read == 0, "3,000 random pastes: none reads as a code (%d did)" % read)
	var base: Array = [NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [V4])), NetOnlineCode.encode(fields(NetOnlineCode.REPLY, [V4, V6], "data", "passive", 5))]
	var mread: int = 0
	for i in range(3000):
		var c: String = String(base[i % 2])
		var a: int = rng.randi_range(0, c.length() - 1)
		var b: int = rng.randi_range(0, c.length() - 1)
		var lo: int = mini(a, b)
		var hi: int = maxi(a, b)
		var k: int = i % 4
		if (k == 0 or k == 3) and (lo == hi or c[lo] == c[hi]):
			continue   # nothing would change
		if k == 0:
			c = c.substr(0, lo) + c[hi] + c.substr(lo + 1, hi - lo - 1) + c[lo] + c.substr(hi + 1)
		elif k == 1:
			c = c.substr(0, a) + c.substr(a + 1)
		elif k == 2:
			c = c.substr(0, a) + NetOnlineCode.ALPHABET[rng.randi_range(0, 31)] + c.substr(a)
		else:
			c = c.substr(0, lo) + c.substr(hi)
		if NetOnlineCode.decode(c).why == "":
			mread += 1
	ok(mread == 0, "3,000 mutated codes (two letters swapped, one dropped, one added, a stretch cut): none reads as a code (%d did)" % mread)


func _init() -> void:
	var negative: bool = OS.get_cmdline_user_args().has("--negative-control")
	if negative:
		var code: String = NetOnlineCode.encode(fields(NetOnlineCode.OFFER, [V4]))
		NetOnlineCode.testBreak = "check"
		var n: int = mutationsRead(code)
		NetOnlineCode.testBreak = "local"
		var home: bool = homeReads()
		NetOnlineCode.testBreak = "host"
		var carried: bool = homeCarried()
		NetOnlineCode.testBreak = ""
		print("control: with the check skipped %d one-letter changes read; with home addresses let through the home code reads: %s; with host candidates carried the stand-in is in the code: %s" % [n, home, carried])
		var caught: bool = n > 0 and home and carried and mutationsRead(code) == 0 and not homeReads() and not homeCarried()
		print(("PASS" if caught else "FAIL") + "  negative control: the three breaks were each caught, and with none the rows pass")
		quit(0 if caught else 1)
		return
	roundTrips()
	pastes()
	refusals()
	descriptions()
	fuzz()
	print("ONLINE CODES: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
