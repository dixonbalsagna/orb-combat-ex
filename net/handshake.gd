class_name NetHandshake
extends RefCounted
## The start of a match over a transport (docs/net/rollback.md section 11): measure the round trip, propose an input
## delay, agree on it. Pure protocol: the host passes its clock (`now`, ms) and the transport, and the handshake reads
## nothing else, so the loopback runs it on simulated time and ENet on the wall clock.
##   1. Ping. Every frame, until it holds `samples` round trips or `timeoutMs` has passed, it sends {hs: "ping", ts}. The
##      other side answers each ping with {hs: "pong", ts} at once, now and for the rest of the match. A round trip is
##      the arrival time minus ts, on this peer's own clock, so the two clocks never have to agree. It includes the wait
##      for the next frame on each side, which every input pays too. Only pings sent once the other peer has been heard
##      from count: an earlier one waited for the other peer to start, not for the link.
##   2. Propose. NetDelay.choose(round trips, this device): this peer's delay.
##   3. Hello. Every frame it sends {hs: "hello", v, match, delay, got}: the protocol version, the match key (seed,
##      setup, roster and data: both peers must play the same match), its proposal, and whether it holds the other's hello.
##      Once it holds the other's hello, the delay is the larger of the two proposals, and the handshake is done. A done
##      peer stops sending hellos but answers any hello whose `got` is false, so a lost last hello costs a frame, not
##      the match.
## A host's hello also carries `offer` (NetOffer: its seed, AI flags and setup, PROTO 10). A joiner given `adopt` checks it
## (NetOffer.check), builds its own match from it (adopt sets matchKey and world), and only then sends its hellos; a refused offer
## fails the handshake with OFFER_REFUSED (offerWhy says which part, for the log). A peer without `adopt` ignores an offer.
## The hello also carries `world`, the world this PC built (NetWorld.digest; NetHost sets it), and two different worlds fail
## the handshake too: `failed` is the sentence the testers read, `worldDiff` the part that differs, for the log.
## While a joiner builds the host's match (adoptPending) it says how far it has got, once a second: {hs: "building", p} with p 0 to 100, and
## 100 once built (NetLan sets `building` from the game; Orb's LAN test of d0e047ef, where a big planet's build on the old PC looked hung).
## A peer that doesn't know the kind ignores it, so it needs no new PROTO.
## The hello also carries `aura`, this PC's player's look (UI's UiAura, NP-02): a look on the friend's screen only. It is never compared,
## never in the match key or a hash, and the other side keeps it raw (`theirAura`) for NetLan to clean before anything reads it. A peer
## that doesn't know the key ignores it.
## The hello also carries `assists`, the automatic helps this PC's player plays with (a Simple layout's auto burst and auto special), and `push`,
## how that player pushes in a beam struggle. Unlike the look, both are part of the match: both PCs set both players' before the first tick
## (NetLan.setUp), so the match key leaves the setup's `assists` and `pushMode` out.
## The hello also carries `c`, the commit this PC's build was made from (NetLan, from the build's stamp). Two different ones fail the
## handshake on the version card, before a joiner builds the host's match: the data hash can't see code, or a data file it doesn't fold.
## A PC with no stamp (a development tree, or an older build) is never refused for it, so it needs no new PROTO.
## A version or match mismatch fails the handshake (`failed` says why) on both sides, and so does a proposal past MAX_DELAY:
## the delay sizes the session's first inputs (NetSession._init fills `delay` ticks), so a peer that asks for millions would
## freeze this one (the audit's F-10). No chooser proposes more than NetDelay's maxDelay.

const PROTO: int = 12   # 12: each hello says its player's automatic helps (`assists`) and struggle push (`push`), set on both PCs before the first tick, and the match key no longer holds the setup's. 2:game packets may carry the AI's takeovers (rollback.md section 13). 3: the digest reads the AI's timers, the match key holds the data hash. 4: game packets may carry the second word (section 14), and the digest reads it. 5: the digest reads a field world's line, swing and store (section 15). 6 (GW1b): the digest reads the buildings' marks and floor damage, every fighter field SimHash reads and the director's per-fighter integers, so a GW1a build and a GW1b build, whose digests differ, refuse each other at the hello instead of reporting false desyncs. 7: the digest reads the beam stream's state (a beam with segments), so a build that reads it and one that doesn't refuse each other. 8: the digest reads the beam in space's fields (a trial beam), the same way. 9: the hello carries the world each PC built (NetWorld), and two different worlds refuse each other at the start. 10: the host's hello offers its match (seed, AI flags, setup) and a joiner builds its own from it (NetOffer), so a PC of 9, which can't, is refused 11: the input record loses escape (its bit 42 spare) and gains taunt, packed as special 4 to 6 (Controls' w14), and the state hash's intent list changes with it, so a build before and one after refuse each other at the hello instead of reporting false desyncs

static var keyPlain: bool = false   # tests only: the match key leaves out the data hash (transport_check's negative control)
static var capDelay: bool = true    # tests only: off for lan_check's negative control (a huge proposal is taken)
static var roundBlind: bool = false   # tests only: hellos of another round are not told apart (lan_check's control: a rematch must then fail)
static var holdIgnored: bool = false   # tests only: the hello goes even while held (lan_check's control: a missing warning gate must be caught)
static var worldBlind: bool = false # tests only: the hello's worlds are not compared (lan_check's negative control: a different ground must start)
static var commitBlind: bool = false # tests only: the hello's builds are not compared (lan_check's negative control: two builds must play)
const DIFFERENT_WORLDS: String = "the two PCs built different worlds. Close both games and try again."   # Legal RL-343: "If it happens again, choose Save a report." comes back with UI's button, and not before
const OFFER_REFUSED: String = "the two PCs have different game files. Use the same copy on both."   # Legal's RL-337 line for different game files: a host's match this copy can't build is one
const MAX_DELAY: int = 8            # the most a peer may propose: NetDelay.DEFAULTS.maxDelay, 133 ms
const BUILD_EVERY_MS: float = 1000.0   # a building joiner says how far it has got this often

var matchKey: String = ""
var commit: String = ""       # this PC's build's commit, hex; "": no stamp
var device: Dictionary = {}
var opts: Dictionary = {}       # NetDelay.choose options
var samples: int = 16           # round trips to measure
var timeoutMs: float = 3000.0   # stop pinging after this long and use what came back (none: NetDelay's no-sample delay)
var pickLarger: bool = true     # tests only: false takes the smaller proposal (the transport check's negative control)

var startMs: float = -1.0
var rtts: Array = []            # measured round trips, ms
var mine: Dictionary = {}       # NetDelay.choose's answer, once the pings are done
var theirs: int = -1            # the other peer's proposal, once its hello arrived
var delay: int = -1             # the agreed delay, once done
var failed: String = ""
var failReason: String = ""   # failed's kind, for UI's card (docs/ui/lan-cards.md section 7): "version", "files", "world" or "slow"
var round: int = 0             # the match this handshake starts: 0 the first, then each rematch; a hello of another round is from another match, and is not this one's
var sawRound: int = -1         # the highest round seen in the other PC's hellos (NetLan: a later one means it has started the rematch)
var theirAgain: int = -1       # the other PC pressed Play again after match number theirAgain (NetLan's rematches)
var choice: Dictionary = {}    # what this PC's player chose for the match this handshake starts (NetLan._choice), said in its hellos for a PC still on the last one ({}: nothing)
var theirPick: String = ""     # the fighter the other PC's player takes after match number theirAgain ("": the one they have)
var theirGround: String = ""   # ... and, a host's, the ground it takes: "new", "fresh" or "kept" ("": not said)
var theirCard: Dictionary = {}   # the other PC's match-over card as it stands, before its player presses: {n, k, pick, ground}. For the screen only: a match is never built from it
const GROUNDS: Array = ["new", "fresh", "kept"]
static var choiceBlind: bool = false   # tests only: the other PC's choice not read (lan_check's control: a friend's pick must then be lost)
var bye: bool = false          # the other PC left (Back to menu, Main menu, Quit)
var hold: bool = false         # a joiner's: its hello waits while true (UI's warning before ready; NetLan.accept_warning)
var world: Dictionary = {}     # NetWorld.digest of this PC's match as built ({}: not sent, as in the loopback checks)
var theirWorld: Dictionary = {}   # the other PC's, from its hello
var worldDiff: String = ""     # which part of the two worlds differs (NetWorld.differs), for the log; the title says DIFFERENT_WORLDS
var offer: Dictionary = {}     # a host's: its match (NetOffer.of), sent in its hello ({}: none)
var adopt: Callable            # a joiner's: func(offer) -> String, builds this PC's match from the host's offer and sets matchKey and world ("" or why not)
var adopted: bool = false
var offerWhy: String = ""      # which part of the host's offer was refused (NetOffer.check, or adopt's answer), for the log; the title says OFFER_REFUSED
var _repings: bool = false     # measure the round trips again after the build: pongs that waited for it measured the build, not the link
var adoptPending: bool = false # a joiner's: adopt started a build that runs over frames (NetLan); no hello and no compare until built()
var blocked: bool = false      # this PC may not play now (Legal RL-362: its Reduce flashing isn't locked on; NetLan.mayPlayFn): it sends no
                               # hello and agrees to nothing, so no match starts on either PC (a host's hello is its offer too)
var doneAt: float = -1.0
var heardAt: float = -1.0       # when the first packet from the other peer arrived
var building: float = -1.0      # a joiner's: its build of the host's match so far, 0 to 1, while adoptPending (NetLan sets it); -1 when the game can't say
var theirBuilding: float = -1.0 # the other PC's build so far, 0 to 1, from its last "building"; -1 none heard
var theirBuildingAt: float = -1.0   # when that arrived
var _buildSentAt: float = -1.0
var _buildFinal: bool = false  # built(): the 100 goes on the next step
var aura = null                # this PC's player's look, sent in the hello (NetLan sets it: a Dictionary, cleaned); null: none sent
var theirAura = null           # the other PC's, as its hello carried it: raw, never trusted (NetLan.peerAura cleans it); null: none came
var assists = null             # the automatic helps this PC's player plays with, names (NetLan sets it before the first hello); null: not said
var theirAssists = null        # the other PC's, raw, never trusted (NetLan.cleanAssists); null: none came
var push = null                # "face" or "stick": how this PC's player pushes in a beam struggle (NetLan sets it); null: not said
var theirPush = null           # the other PC's, raw (NetLan.cleanPush)


func _init(matchKey_: String, device_: Dictionary, opts_: Dictionary = {}) -> void:
	matchKey = matchKey_
	device = device_
	opts = opts_


func done() -> bool:
	return delay >= 0


## One frame: what this peer sends.
func step(now: float, tr: NetTransport) -> void:
	if startMs < 0.0:
		startMs = now
	if failed != "" or done():
		return
	if _repings:
		_repings = false
		if mine.is_empty():
			rtts.clear()
			heardAt = now
			startMs = now
	if adoptPending and building >= 0.0 and (_buildSentAt < 0.0 or now - _buildSentAt >= BUILD_EVERY_MS):
		tr.send(now, {"hs": "building", "p": int(roundf(clampf(building, 0.0, 1.0) * 100.0))})   # the host's card says how far this PC's build is
		_buildSentAt = now
	if _buildFinal:
		_buildFinal = false
		tr.send(now, {"hs": "building", "p": 100})
	if mine.is_empty():
		if rtts.size() >= samples or now - startMs >= timeoutMs:
			mine = NetDelay.choose(rtts, device, opts)
			_agree(now)
		else:
			tr.send(now, {"hs": "ping", "ts": now})
	if not mine.is_empty() and theirs >= 0:
		_agree(now)   # a held joiner agrees on its first step after its player has read the warning; the host's next hello then has its answer
		if done():
			return
	if not mine.is_empty() and not done() and not (adopt.is_valid() and not adopted) and not adoptPending and not blocked and (not hold or holdIgnored):   # a joiner says hello once it has the host's match, and once its player has read the warning
		tr.send(now, _hello())


## A handshake packet from the other peer (any packet with an "hs" field), at any time, during the match too.
func take(now: float, pk: Dictionary, tr: NetTransport) -> void:
	if heardAt < 0.0:
		heardAt = now
	match str(pk.get("hs", "")):
		"again":   # the other PC pressed Play again (NetLan.play_again), after its match number n
			var n = pk.get("n", -1)
			if (n is int or n is float) and int(n) >= 0 and int(n) < 1000000:
				_heardAgain(int(n), pk)
		"card":   # the other PC's match-over card after its match number n, its k-th telling: only a newer one is taken (they can arrive out of order)
			var cn = pk.get("n", -1)
			var ck = pk.get("k", -1)
			if not choiceBlind and (cn is int or cn is float) and (ck is int or ck is float) and int(cn) >= 0 and int(cn) < 1000000 and int(ck) >= 0 \
					and (theirCard.is_empty() or int(cn) > int(theirCard.n) or (int(cn) == int(theirCard.n) and int(ck) > int(theirCard.k))):
				theirCard = {"n": int(cn), "k": int(ck), "pick": _pickOf(pk), "ground": _groundOf(pk)}
		"bye":   # the other PC left
			bye = true
		"building":   # the other PC builds the match, this far (a joiner, before its hello); only a number 0 to 100 is taken
			var p = pk.get("p", -1)
			if (p is int or p is float) and float(p) >= 0.0 and float(p) <= 100.0:
				theirBuilding = float(p) / 100.0
				theirBuildingAt = now
		"ping":
			tr.send(now, {"hs": "pong", "ts": pk.get("ts", 0.0)})
		"pong":
			# a ping sent before the other peer was there waited for it, not for the link: only later ones count
			if mine.is_empty() and float(pk.get("ts", -1.0)) >= heardAt:
				rtts.append(now - float(pk.get("ts", now)))
		"hello":
			if failed != "":   # refused already: its one answer is sent, so two refusing PCs don't answer each other for ever
				return
			var r = pk.get("r", 0)
			if r is int or r is float:
				sawRound = maxi(sawRound, int(r))
				if int(r) >= 1 and int(r) < 1000000:   # a rematch's hello says what its sender chose, as its "again" did
					_heardAgain(int(r) - 1, pk)
			if not roundBlind and not ((r is int or r is float) and int(r) == round):
				return   # a hello of another match: the one before a rematch, or the next (NetLan starts it on sawRound)
			if int(pk.get("v", -1)) != PROTO:
				failed = "protocol %s, this peer speaks %d" % [str(pk.get("v")), PROTO]
				failReason = "version"
				return
			var c = pk.get("c", "")
			if not commitBlind and commit != "" and c is String and c.length() <= 40 and c.is_valid_hex_number() and c != commit:
				failed = "the other PC's build is of commit %s, this one's of %s" % [c, commit]
				failReason = "version"
				tr.send(now, _hello())   # once: so the other PC refuses too
				return
			if pk.has("aura"):
				theirAura = pk.get("aura")   # a look, kept raw: NetLan cleans it; nothing below compares it
			if pk.has("assists"):
				theirAssists = pk.get("assists")
			if pk.has("push"):
				theirPush = pk.get("push")
			if adopt.is_valid() and not adopted:   # the host's match first: this PC builds its own from it, then compares as below
				var o = pk.get("offer", null)
				var bad: String = NetOffer.check(o)
				if bad == "":
					bad = String(adopt.call(o))
				if bad != "":
					offerWhy = bad
					failed = OFFER_REFUSED
					failReason = "files"
					tr.send(now, _hello())   # once, with this PC's own match: the host refuses it too, and doesn't wait
					return
				adopted = true
				_repings = true
			if adoptPending:
				return   # its match is still being built here: the host's next hellos are compared once it is
			if str(pk.get("match", "")) != matchKey:
				failed = "the other peer is in another match (%s, this one %s)" % [str(pk.get("match")), matchKey]
				failReason = "files"
				tr.send(now, _hello())   # once: so the other PC refuses too, rather than waiting for a hello this one won't send
				return
			var w = pk.get("world", {})
			theirWorld = w if w is Dictionary else {"g": "?"}   # not a world: fails as one that differs
			var why: String = "" if worldBlind else NetWorld.differs(world, theirWorld)
			if why != "":
				worldDiff = why
				failed = DIFFERENT_WORLDS
				failReason = "world"
				tr.send(now, _hello())   # once: so the other PC sees the two worlds too, even if this one had sent no hello yet (it stops sending once failed)
				return
			var asked = pk.get("delay", -1)
			if not (asked is int or asked is float) or (capDelay and int(asked) > MAX_DELAY):
				failed = "the other PC asked for an input wait of %s ticks; at most %d" % [str(asked).left(24), MAX_DELAY]
				failReason = "slow"
				return
			theirs = int(asked)
			_agree(now)
			if done() and not bool(pk.get("got", false)):
				tr.send(now, _hello())


## The other PC pressed Play again after match number n, with its player's choice for the next. The choice is another PC's word: the pick is a short text or nothing (NetLan checks it
## against the roster), the ground one of the three words or nothing.
func _heardAgain(n: int, pk: Dictionary) -> void:
	if n < theirAgain:
		return   # an old one, late
	theirAgain = n
	if choiceBlind:
		return
	theirPick = _pickOf(pk)
	theirGround = _groundOf(pk)


## A choice is another PC's word: the pick a short text or nothing (NetLan checks it against the roster), the ground one of the three words or nothing.
static func _pickOf(pk: Dictionary) -> String:
	var p = pk.get("pick", "")
	return p if p is String and p.length() <= 64 else ""


static func _groundOf(pk: Dictionary) -> String:
	var g = pk.get("ground", "")
	return g if g is String and GROUNDS.has(g) else ""


## The match adopt started is built (matchKey and world set): the hellos go, and the round trips are measured again.
func built() -> void:
	adoptPending = false
	_repings = true
	_buildFinal = _buildSentAt >= 0.0   # a host told of the build hears it end


func _agree(now: float) -> void:
	if done() or mine.is_empty() or theirs < 0 or blocked or (hold and not holdIgnored):   # held: not done, so no session and no answer, until the warning is read
		return
	delay = maxi(int(mine.delay), theirs) if pickLarger else mini(int(mine.delay), theirs)
	doneAt = now


func _hello() -> Dictionary:
	var h := {"hs": "hello", "v": PROTO, "r": round, "match": matchKey, "delay": int(mine.get("delay", 0)), "got": theirs >= 0}   # no proposal yet only when a refusal answers: a world that differs is refused before the delay is read
	if commit != "":
		h["c"] = commit
	if not world.is_empty():
		h["world"] = world
	if not offer.is_empty():
		h["offer"] = offer
	if aura != null:
		h["aura"] = aura
	if assists != null:
		h["assists"] = assists
	if push != null:
		h["push"] = push
	h.merge(choice)
	return h


## The match key both peers must share: seed, AI flags, setup and the data hash. The hash (SimReplay.dataHash) covers
## the data files and the computer's level the match runs at, so call this after newMatch: a setup with no aiLevel runs
## at the level the process last held (DirAI.levelOf), and a peer left on another level is refused here.
static func keyOf(seed: int, ai: Dictionary, setup: Dictionary) -> String:
	var held: Dictionary = setup.duplicate()
	held.erase("assists")   # these two are each PC's own, said in the hello and set on both before the first tick (NetLan)
	held.erase("pushMode")
	var key: String = "%d|%s|%s" % [seed, JSON.stringify(ai, "", true), JSON.stringify(held, "", true)]
	return key if keyPlain else key + "|" + SimReplay.dataHash(setup)
