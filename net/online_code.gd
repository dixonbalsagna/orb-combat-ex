class_name NetOnlineCode
extends RefCounted
## The codes two players swap to play online (docs/net/plans/online-webrtc.md section 2; Legal's terms, online-play-terms.md B3 to B5).
## The host's game makes an offer code, the friend's game reads it and makes a reply code, and the host's game reads that. A code carries
## only what the other game needs to reach this one: the version, offer or reply, the ICE user name and password, the DTLS fingerprint,
## the address and port of each candidate on the public internet (a server-reflexive one, what Cloudflare's address server saw, or a
## host candidate whose address is public, as a computer's own IPv6 address can be) and, in a reply, 16 bits of the offer it answers.
## No home-network address: a candidate on one, and any candidate's related address, are never carried. The other game
## rebuilds a whole SDP from a fixed template and these fields (toSdp), so nothing pasted is ever handed to WebRTC as text.
##
## The letters are Crockford's base32 (no I, L, O or U), case-blind: a paste ignores spaces, dashes and line breaks and reads O as 0 and
## I or L as 1. Bits, most significant first: a 20-bit check (the first SHA-256 bits of everything after it), version u8, kind 1 bit,
## mid 2 bits (MIDS), DTLS setup 2 bits (SETUPS), candidate count 3 bits (1 to MAX_CANDS), a reply's offer tag u16, the user name's
## length less UFRAG_MIN in 5 bits and its characters at 6 bits each (ICE_CHARS), the password's length less PWD_MIN in 6 bits and its
## characters, the 32-byte fingerprint, then each candidate: family 1 bit (0 IPv4, 1 IPv6), the address, the port u16. Zero bits pad it
## to whole letters, and the check covers them. One IPv4 candidate makes an offer of about 102 letters.
##
## A pasted code is read as any packet from outside is (Legal B5): its size before anything else, its letters, its check, its version,
## then every field's length and kind; an address that isn't on the public internet is refused, so a made-up code can't point this
## game at a device on the home network. A code is an address (Legal B3): nothing here prints, and the callers never log one.

const VERSION: int = 1
const ALPHABET: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"   # Crockford's base32
const MAX_TEXT: int = 400        # a paste's characters, spaces and line breaks included: longer is refused before anything is read
const MAX_LETTERS: int = 200     # its letters
const MIN_LETTERS: int = 60      # fewer can't hold a code
const MAX_CANDS: int = 4
const OFFER: int = 0
const REPLY: int = 1
const MIDS: Array = ["0", "data"]                     # the data section's name: a browser's, then libdatachannel's
const SETUPS: Array = ["actpass", "active", "passive"]   # DTLS roles: an offer's, then an answer's two
const ICE_CHARS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"   # RFC 8839's ice-char
const UFRAG_MIN: int = 4
const UFRAG_MAX: int = UFRAG_MIN + 31
const PWD_MIN: int = 22
const PWD_MAX: int = PWD_MIN + 63
const CHECK_BITS: int = 20
const FP_BYTES: int = 32

## A negative control's only (net/tools/online_code_check.gd): "check" skips the check, "local" lets home and loopback addresses through,
## "host" carries host candidates too. The game never sets it.
static var testBreak: String = ""

## CI's webrtc_check only: two games on one runner with no address server meet on the runner's own addresses, so the codes carry and
## accept addresses that aren't public there. The game never sets it.
static var localTest: bool = false


## Bits, most significant first, one byte per bit.
class Bits:
	var b: PackedByteArray = PackedByteArray()
	var at: int = 0

	func put(v: int, n: int) -> void:
		for i in range(n - 1, -1, -1):
			b.append((v >> i) & 1)

	func putBytes(p: PackedByteArray) -> void:
		for x in p:
			put(x, 8)

	func left() -> int:
		return b.size() - at

	## The next n bits as a number, or -1 when there aren't n left.
	func take(n: int) -> int:
		if n > left():
			return -1
		var v: int = 0
		for i in range(n):
			v = (v << 1) | b[at]
			at += 1
		return v

	func takeBytes(n: int) -> PackedByteArray:
		var out := PackedByteArray()
		for i in range(n):
			var v: int = take(8)
			if v < 0:
				return PackedByteArray()
			out.append(v)
		return out


## The code for these fields, or "" if they can't be carried (or the code would be past MAX_LETTERS). f: kind (OFFER or REPLY), mid, setup, ufrag, pwd, fp (32 bytes), cands
## ([[address, port], ...], public ones only, 1 to MAX_CANDS) and, for a reply, of (tagOf the offer it answers).
static func encode(f: Dictionary) -> String:
	var kind: int = int(f.get("kind", -1))
	var mid: int = MIDS.find(String(f.get("mid", "")))
	var setup: int = SETUPS.find(String(f.get("setup", "")))
	var ufrag: String = String(f.get("ufrag", ""))
	var pwd: String = String(f.get("pwd", ""))
	var fp = f.get("fp", PackedByteArray())
	var cands: Array = f.get("cands", [])
	if not [OFFER, REPLY].has(kind) or mid < 0 or setup < 0 or not _iceText(ufrag, UFRAG_MIN, UFRAG_MAX) or not _iceText(pwd, PWD_MIN, PWD_MAX):
		return ""
	if not (fp is PackedByteArray) or (fp as PackedByteArray).size() != FP_BYTES or cands.is_empty() or cands.size() > MAX_CANDS:
		return ""
	var p := Bits.new()
	p.put(VERSION, 8)
	p.put(kind, 1)
	p.put(mid, 2)
	p.put(setup, 2)
	p.put(cands.size(), 3)
	if kind == REPLY:
		p.put(int(f.get("of", 0)) & 0xFFFF, 16)
	p.put(ufrag.length() - UFRAG_MIN, 5)
	for c in ufrag:
		p.put(ICE_CHARS.find(c), 6)
	p.put(pwd.length() - PWD_MIN, 6)
	for c in pwd:
		p.put(ICE_CHARS.find(c), 6)
	p.putBytes(fp)
	for c in cands:
		if not (c is Array) or (c as Array).size() != 2:
			return ""
		var a: PackedByteArray = addrBytes(String(c[0]))
		var port: int = int(c[1])
		if a.is_empty() or port < 1 or port > 65535:
			return ""
		p.put(0 if a.size() == 4 else 1, 1)
		p.putBytes(a)
		p.put(port, 16)
	while (CHECK_BITS + p.b.size()) % 5 != 0:
		p.put(0, 1)
	var all := Bits.new()
	all.put(_check(p.b), CHECK_BITS)
	all.b.append_array(p.b)
	var out: String = ""
	while all.left() > 0:
		out += ALPHABET[all.take(5)]
	return out if out.length() <= MAX_LETTERS else ""   # never a code the other game would refuse


## A pasted text read as a code: {"why": ""} and its fields (kind, mid, setup, ufrag, pwd, fp, cands, of), or {"why": reason}:
## "code_bad" (not a whole code from this game), "version" (a code from another version of the game).
static func decode(text) -> Dictionary:
	var bad: Dictionary = {"why": "code_bad"}
	if not (text is String) or String(text).length() > MAX_TEXT:
		return bad
	var letters: String = normalize(text)
	if letters.length() < MIN_LETTERS or letters.length() > MAX_LETTERS:
		return bad
	var all := Bits.new()
	for c in letters:
		all.put(ALPHABET.find(c), 5)
	var chk: int = all.take(CHECK_BITS)
	var rest := Bits.new()
	rest.b = all.b.slice(CHECK_BITS)
	if chk != _check(rest.b) and testBreak != "check":
		return bad
	if rest.take(8) != VERSION:
		return {"why": "version"}
	var f: Dictionary = {"why": ""}
	f.kind = rest.take(1)
	var mid: int = rest.take(2)
	var setup: int = rest.take(2)
	var n: int = rest.take(3)
	if f.kind < 0 or mid < 0 or mid >= MIDS.size() or setup < 0 or setup >= SETUPS.size() or n < 1 or n > MAX_CANDS:
		return bad
	if (f.kind == OFFER) != (setup == 0):   # an offer is actpass; an answer is active or passive
		return bad
	f.mid = MIDS[mid]
	f.setup = SETUPS[setup]
	f.of = rest.take(16) if f.kind == REPLY else -1
	f.ufrag = _takeIce(rest, 5, UFRAG_MIN)
	f.pwd = _takeIce(rest, 6, PWD_MIN)
	f.fp = rest.takeBytes(FP_BYTES)
	if f.of == -1 and f.kind == REPLY or String(f.ufrag) == "" or String(f.pwd) == "" or (f.fp as PackedByteArray).size() != FP_BYTES:
		return bad
	var cands: Array = []
	for i in range(n):
		var fam: int = rest.take(1)
		if fam < 0:
			return bad
		var a: PackedByteArray = rest.takeBytes(4 if fam == 0 else 16)
		var port: int = rest.take(16)
		if a.is_empty() or port < 1 or not (testBreak == "local" or localTest or public(a)):
			return bad
		var c: Array = [addrText(a), port]
		if cands.has(c):
			return bad
		cands.append(c)
	if rest.left() >= 5 or rest.take(rest.left()) != 0:   # only the padding is left, and it's zero
		return bad
	f.cands = cands
	return f


## decode, then the kind this game expects: "code_kind" when the player pasted the other kind (a host its own offer, a joiner a reply).
static func read(text, want: int) -> Dictionary:
	var f: Dictionary = decode(text)
	if f.why == "" and int(f.kind) != want:
		return {"why": "code_kind"}
	return f


## A paste's letters: upper case, without spaces, dashes and line breaks, O read as 0 and I or L as 1; "" if any other character is in it.
static func normalize(text: String) -> String:
	var out: String = ""
	for c in text.to_upper():
		if " \t\r\n-".contains(c):
			continue
		if c == "O":
			c = "0"
		elif c == "I" or c == "L":
			c = "1"
		if not ALPHABET.contains(c):
			return ""
		out += c
	return out


## 16 bits that name an offer code, the same however it was pasted: a reply carries its offer's, so a reply made for an older code is
## known at the paste ("code_old"), not after the connection's wait.
static func tagOf(code: String) -> int:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(normalize(code).to_ascii_buffer())
	var d: PackedByteArray = h.finish()
	return (d[0] << 8) | d[1]


## This game's own local description, made into a code: {"code": code, "why": ""}, or {"why": "no_internet"} when no candidate holds a
## public address (the address server never answered), or {"why": "sdp"} when the description isn't one this format can carry.
## more: candidate lines that came on their own (WebRTCPeerConnection's ice_candidate_created), "candidate:..." or "a=candidate:...".
## Only UDP candidates of component 1 with a public address are carried (server-reflexive ones, and host ones whose address is public),
## IPv4 first, without their related address; the last are left out if the code would be too long.
static func fromSdp(kind: int, sdp: String, more: Array = [], of: int = 0) -> Dictionary:
	var f: Dictionary = {"kind": kind, "mid": "", "setup": "", "ufrag": "", "pwd": "", "fp": PackedByteArray(), "cands": [], "of": of}
	var lines: Array = []
	for l in sdp.split("\n"):
		lines.append(String(l).strip_edges())
	for l in more:
		lines.append(String(l).strip_edges())
	var v4: Array = []
	var v6: Array = []
	for l in lines:
		if l.begins_with("a=mid:") and String(f.mid) == "":
			f.mid = l.substr(6)
		elif l.begins_with("a=ice-ufrag:") and String(f.ufrag) == "":
			f.ufrag = l.substr(12)
		elif l.begins_with("a=ice-pwd:") and String(f.pwd) == "":
			f.pwd = l.substr(10)
		elif l.begins_with("a=setup:") and String(f.setup) == "":
			f.setup = l.substr(8)
		elif l.begins_with("a=fingerprint:") and (f.fp as PackedByteArray).is_empty():
			f.fp = _fingerprint(l.substr(14))
		elif l.begins_with("a=candidate:") or l.begins_with("candidate:"):
			var c: Array = _candidate(l.trim_prefix("a="))
			if c.is_empty():
				continue
			var into: Array = v4 if addrBytes(String(c[0])).size() == 4 else v6
			if not v4.has(c) and not v6.has(c):
				into.append(c)
	f.cands = (v4 + v6).slice(0, MAX_CANDS)
	if (f.cands as Array).is_empty():
		return {"why": "no_internet"}
	var code: String = encode(f)
	while code == "" and (f.cands as Array).size() > 1:   # too long: the last candidates go (IPv6 before IPv4) until it fits
		(f.cands as Array).pop_back()
		code = encode(f)
	return {"code": code, "why": ""} if code != "" else {"why": "sdp"}


## The whole SDP for a code's fields, as the other game's WebRTC is handed it (set_remote_description): a fixed template, the code's
## fields in their places, and its candidates with no related address. Lines end in CR LF.
static func toSdp(f: Dictionary) -> String:
	var mid: String = String(f.mid)
	var fp: PackedByteArray = f.fp
	var hexes: Array = []
	for x in fp:
		hexes.append("%02X" % x)
	var s: Array = [
		"v=0",
		"o=- %d 0 IN IP4 127.0.0.1" % (1 + ((fp[0] << 16) | (fp[1] << 8) | fp[2])),   # a session number: any, so the fingerprint's first bytes
		"s=-",
		"t=0 0",
		"a=group:BUNDLE " + mid,
		"a=msid-semantic:WMS *",
		"m=application 9 UDP/DTLS/SCTP webrtc-datachannel",
		"c=IN IP4 0.0.0.0",
		"a=mid:" + mid,
		"a=ice-ufrag:" + String(f.ufrag),
		"a=ice-pwd:" + String(f.pwd),
		"a=fingerprint:sha-256 " + ":".join(hexes),
		"a=setup:" + String(f.setup),
		"a=sctp-port:5000",
		"a=max-message-size:262144",
	]
	var i: int = 0
	for c in f.cands:
		var v6: bool = String(c[0]).contains(":")
		s.append("a=candidate:%d 1 UDP %d %s %d typ srflx raddr %s rport 0" % [i + 1, (100 << 24) | ((65535 - i) << 8) | 255, String(c[0]), int(c[1]), "::" if v6 else "0.0.0.0"])
		i += 1
	s.append("a=end-of-candidates")
	return "\r\n".join(s) + "\r\n"


## An address's bytes (4 for IPv4, 16 for IPv6), or empty if it isn't one written as this format reads it: dotted IPv4, or IPv6 in
## hexadecimal groups with at most one "::" (no zone, no IPv4 tail).
static func addrBytes(a: String) -> PackedByteArray:
	if a.length() > 39:
		return PackedByteArray()
	if a.contains("."):
		var parts: PackedStringArray = a.split(".")
		if parts.size() != 4:
			return PackedByteArray()
		var out := PackedByteArray()
		for p in parts:
			if p == "" or p.length() > 3 or not p.is_valid_int() or p.begins_with("+") or p.begins_with("-") or int(p) > 255:
				return PackedByteArray()
			out.append(int(p))
		return out
	if not a.contains(":") or a.count("::") > 1:
		return PackedByteArray()
	var halves: PackedStringArray = a.split("::")
	var head: Array = _groups(halves[0])
	var tail: Array = _groups(halves[1]) if halves.size() == 2 else []
	if head.has(-1) or tail.has(-1):
		return PackedByteArray()
	var n: int = head.size() + tail.size()
	if (halves.size() == 1 and n != 8) or (halves.size() == 2 and n > 7):
		return PackedByteArray()
	var gs: Array = head + []
	for k in range(8 - n):
		gs.append(0)
	gs += tail
	var out6 := PackedByteArray()
	for g in gs:
		out6.append((int(g) >> 8) & 0xFF)
		out6.append(int(g) & 0xFF)
	return out6


## An address's text from its bytes: dotted IPv4, or IPv6 as eight lower-case groups.
static func addrText(a: PackedByteArray) -> String:
	if a.size() == 4:
		return "%d.%d.%d.%d" % [a[0], a[1], a[2], a[3]]
	var gs: Array = []
	for i in range(0, 16, 2):
		gs.append("%x" % ((a[i] << 8) | a[i + 1]))
	return ":".join(gs)


## Whether an address is on the public internet: not unspecified, loopback, private, shared (carrier NAT), link-local, multicast or
## reserved, and not an IPv4 address written as IPv6. The documentation ranges pass: they reach nothing.
static func public(a: PackedByteArray) -> bool:
	if a.size() == 4:
		var x: int = a[0]
		var y: int = a[1]
		return not (x == 0 or x == 10 or x == 127 or x >= 224 or (x == 100 and y >= 64 and y < 128) or (x == 169 and y == 254) \
			or (x == 172 and y >= 16 and y < 32) or (x == 192 and y == 168) or (x == 192 and y == 0 and a[2] == 0) or (x == 198 and (y == 18 or y == 19)))
	if a.size() != 16:
		return false
	var zero10: bool = true
	for i in range(10):
		if a[i] != 0:
			zero10 = false
	if zero10:   # ::, ::1, IPv4 written as IPv6 (::ffff:a.b.c.d and the old ::a.b.c.d)
		return false
	return not (a[0] == 0xFF or (a[0] & 0xFE) == 0xFC or (a[0] == 0xFE and (a[1] & 0xC0) == 0x80))


static func _check(bits: PackedByteArray) -> int:
	var bytes := PackedByteArray()
	var v: int = 0
	var k: int = 0
	for x in bits:
		v = (v << 1) | x
		k += 1
		if k == 8:
			bytes.append(v)
			v = 0
			k = 0
	if k > 0:
		bytes.append(v << (8 - k))
	bytes.append(bits.size() & 0xFF)
	bytes.append((bits.size() >> 8) & 0xFF)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	var d: PackedByteArray = h.finish()
	return (d[0] << 12) | (d[1] << 4) | (d[2] >> 4)


static func _iceText(s: String, lo: int, hi: int) -> bool:
	if s.length() < lo or s.length() > hi:
		return false
	for c in s:
		if not ICE_CHARS.contains(c):
			return false
	return true


static func _takeIce(b: Bits, lenBits: int, least: int) -> String:
	var n: int = b.take(lenBits)
	if n < 0:
		return ""
	var s: String = ""
	for i in range(n + least):
		var c: int = b.take(6)
		if c < 0:
			return ""
		s += ICE_CHARS[c]
	return s


## "AB:CD:..." as 32 bytes, or empty.
static func _fingerprint(v: String) -> PackedByteArray:
	var parts: PackedStringArray = v.strip_edges().split(" ")
	if parts.size() != 2 or parts[0].to_lower() != "sha-256":
		return PackedByteArray()
	var hexes: PackedStringArray = parts[1].split(":")
	if hexes.size() != FP_BYTES:
		return PackedByteArray()
	var out := PackedByteArray()
	for h in hexes:
		if h.length() != 2 or not h.is_valid_hex_number():
			return PackedByteArray()
		out.append(h.hex_to_int())
	return out


## "candidate:<foundation> <component> <transport> <priority> <address> <port> typ <type> ...": [address, port] for a UDP
## candidate of component 1, server-reflexive or host, with a public address, else [].
static func _candidate(l: String) -> Array:
	var t: PackedStringArray = l.split(" ", false)
	if t.size() < 8 or t[1] != "1" or t[2].to_upper() != "UDP" or t[6] != "typ":
		return []
	if t[7] != "srflx" and t[7] != "host":
		return []
	var a: PackedByteArray = addrBytes(t[4])
	if a.is_empty() or not t[5].is_valid_int() or int(t[5]) < 1 or int(t[5]) > 65535:
		return []
	if not public(a) and testBreak != "host" and not localTest:
		return []
	return [addrText(a), int(t[5])]


## IPv6 groups of one side of a "::": their numbers, -1 for a group that isn't 1 to 4 hex digits.
static func _groups(s: String) -> Array:
	if s == "":
		return []
	var out: Array = []
	for g in s.split(":"):
		out.append(g.hex_to_int() if g.length() >= 1 and g.length() <= 4 and g.is_valid_hex_number() else -1)
	return out
