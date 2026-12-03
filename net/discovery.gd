class_name NetDiscovery
extends RefCounted
## Finding a LAN game without an address (docs/net/plans/lan-host-join.md step 4; Legal RL-338; UI's J1 and "Type a code" in
## docs/ui/lan-cards.md). A joiner asks the home network "who" once a second; a PC that is hosting, and waiting for its friend,
## answers "here" with its code. The code is four letters made from the host's address on the home network (its last number and a
## check), so Legal treats it as the address: shown on screen only, sent only in an answer, never written to a log, a report, a replay,
## the settings or a file name. An answer is listed only if it is well formed, of this protocol, from the same home network (/24), and
## its code is the sender's own address, so no other text from it is ever shown. A host answers only while it hosts and waits: one
## friend, and nothing once a match is running or it has stopped. Pure logic: the link is a NetDiscovery.Link (a UDP port in the game,
## NetDiscoveryUdp; an in-memory bus in the checks), so every rule here runs in lan_check with no socket.

const PORT: int = 47101                   # the discovery port, next to the game's (NetLan.PORT)
const LETTERS: String = "ACDEFHJKMNPRTVWX"   # 16 letters, none that reads as a digit or as another letter (no B G I L O Q S U Y Z)
const CODE_LEN: int = 4
const ASK_EVERY_MS: float = 1000.0        # a joiner's "who"
const GREY_MS: float = 3000.0             # a game not heard again this long is greyed
const DROP_MS: float = 6000.0             # ... and goes
const MAX_BYTES: int = 256                # a discovery packet larger than this is dropped unread

static var checkOff: bool = false         # tests only: answers listed unchecked (lan_check's control: a spoofed answer must be caught)


## A discovery link: send a packet to an address, and what has arrived since the last call ([{from, pk}]).
class Link:
	extends RefCounted
	func send(_to: String, _pk: Dictionary) -> void:
		pass
	func receive() -> Array:
		return []


## The checks' link: an in-memory home network. Every packet to "*" reaches every other member; to an address, that member.
class Bus:
	extends RefCounted
	var boxes: Dictionary = {}   # address -> [{from, pk}]
	func join(addr: String) -> BusLink:
		boxes[addr] = []
		return BusLink.new(self, addr)


class BusLink:
	extends Link
	var bus: Bus
	var addr: String
	func _init(b: Bus, a: String) -> void:
		bus = b
		addr = a
	func send(to: String, pk: Dictionary) -> void:
		for k in bus.boxes:
			if k != addr and (to == "*" or to == k):
				bus.boxes[k].append({"from": addr, "pk": pk.duplicate(true)})
	func receive() -> Array:
		var out: Array = bus.boxes[addr]
		bus.boxes[addr] = []
		return out


## The code for a host's address on its home network: its last number and a check, as four letters.
static func codeOf(addr: String) -> String:
	var o: int = int(addr.get_slice(".", 3))
	var v: int = (o << 8) | _check(o)
	var s: String = ""
	for i in range(CODE_LEN):
		s = LETTERS[v & 15] + s
		v >>= 4
	return s


## The host's last number from a code, or -1 if it isn't one: its length, its letters and its check. Any one letter typed wrong fails
## the check (the check is a one-to-one function of the number).
static func octetOf(code) -> int:
	if not (code is String) or String(code).length() != CODE_LEN:
		return -1
	var v: int = 0
	for ch in String(code):
		var i: int = LETTERS.find(ch)
		if i < 0:
			return -1
		v = (v << 4) | i
	var o: int = v >> 8
	return o if (v & 0xFF) == _check(o) and o >= 1 and o <= 254 else -1


static func _check(o: int) -> int:
	return ((o * 151) ^ 0xA5) & 0xFF


## The address a code names on this PC's home network (its /24 prefix, "192.168.1."), or "" if the code isn't one.
static func addrOf(code, prefix: String) -> String:
	var o: int = octetOf(code)
	return prefix + str(o) if o >= 0 and prefix != "" else ""


static func prefixOf(addr: String) -> String:
	return addr.left(addr.rfind(".") + 1)


var link: Link
var me: String = ""             # this PC's address on the home network
var hosting: bool = false       # answering "who" (the Host card open, waiting for a friend)
var finding: bool = false       # asking "who" (the Join card open)
var _askAt: float = -1.0
var games: Array = []           # a joiner's: [{code, state, first, last}], in the order first heard


func _init(link_: Link, me_: String) -> void:
	link = link_
	me = me_


func code() -> String:
	return codeOf(me)


## One frame: a host answers, a joiner asks and lists.
func poll(now: float) -> void:
	if finding and (_askAt < 0.0 or now - _askAt >= ASK_EVERY_MS):
		_askAt = now
		link.send("*", {"d": "who", "v": NetHandshake.PROTO})
	for m in link.receive():
		var from: String = String(m.get("from", ""))
		var pk = m.get("pk")
		if not (pk is Dictionary) or var_to_bytes(pk).size() > MAX_BYTES or not _home(from):
			continue
		match str(pk.get("d", "")):
			"who":
				if hosting and int(pk.get("v", -1)) == NetHandshake.PROTO:
					link.send(from, {"d": "here", "v": NetHandshake.PROTO, "code": code(), "state": "waiting"})
			"here":
				if finding:
					heard(pk, from, now)


## A joiner's: list an answer, if it is one. True if listed (new or seen again).
func heard(pk: Dictionary, from: String, now: float) -> bool:
	if not checkOff:
		if int(pk.get("v", -1)) != NetHandshake.PROTO or str(pk.get("state", "")) != "waiting" or not _home(from):
			return false
		if octetOf(pk.get("code")) < 0 or octetOf(pk.get("code")) != int(from.get_slice(".", 3)):
			return false   # not a code, or not the sender's own address: nothing from it is shown
	var c: String = str(pk.get("code", "")).left(CODE_LEN)
	for g in games:
		if g.code == c:
			g.last = now
			return true
	games.append({"code": c, "state": "waiting", "first": now, "last": now})
	return true


## The list UI draws (J1): each game's code and its state ("waiting", or "quiet" when not heard for GREY_MS), first heard first; a game
## not heard for DROP_MS goes.
func list(now: float) -> Array:
	games = games.filter(func(g): return now - float(g.last) < DROP_MS)
	return games.map(func(g): return {"code": g.code, "state": "quiet" if now - float(g.last) >= GREY_MS else "waiting"})


## Same home network: the /24 of this PC's address (RL-230's filter, as the game's listener has it).
func _home(from: String) -> bool:
	return me != "" and from != me and NetEnetTransport.allowed(from, prefixOf(me)) and from.get_slice_count(".") == 4
