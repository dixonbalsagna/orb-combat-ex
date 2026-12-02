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
## The hello also carries `world`, the world this PC built (NetWorld.digest; NetHost sets it), and two different worlds fail
## the handshake too: `failed` is the sentence the testers read, `worldDiff` the part that differs, for the log.
## A version or match mismatch fails the handshake (`failed` says why) on both sides, and so does a proposal past MAX_DELAY:
## the delay sizes the session's first inputs (NetSession._init fills `delay` ticks), so a peer that asks for millions would
## freeze this one (the audit's F-10). No chooser proposes more than NetDelay's maxDelay.

const PROTO: int = 9   # 2: game packets may carry the AI's takeovers (rollback.md section 13). 3: the digest reads the AI's timers, the match key holds the data hash. 4: game packets may carry the second word (section 14), and the digest reads it. 5: the digest reads a field world's line, swing and store (section 15). 6 (GW1b): the digest reads the buildings' marks and floor damage, every fighter field SimHash reads and the director's per-fighter integers, so a GW1a build and a GW1b build, whose digests differ, refuse each other at the hello instead of reporting false desyncs. 7: the digest reads the beam stream's state (a beam with segments), so a build that reads it and one that doesn't refuse each other. 8: the digest reads the beam in space's fields (a trial beam), the same way. 9: the hello carries the world each PC built (NetWorld), and two different worlds refuse each other at the start

static var keyPlain: bool = false   # tests only: the match key leaves out the data hash (transport_check's negative control)
static var capDelay: bool = true    # tests only: off for lan_check's negative control (a huge proposal is taken)
static var worldBlind: bool = false # tests only: the hello's worlds are not compared (lan_check's negative control: a different ground must start)
const DIFFERENT_WORLDS: String = "the two PCs built different worlds. Close both games and try again. If it happens again, say so in the report channel."
const MAX_DELAY: int = 8            # the most a peer may propose: NetDelay.DEFAULTS.maxDelay, 133 ms

var matchKey: String = ""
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
var world: Dictionary = {}     # NetWorld.digest of this PC's match as built ({}: not sent, as in the loopback checks)
var theirWorld: Dictionary = {}   # the other PC's, from its hello
var worldDiff: String = ""     # which part of the two worlds differs (NetWorld.differs), for the log; the title says DIFFERENT_WORLDS
var doneAt: float = -1.0
var heardAt: float = -1.0       # when the first packet from the other peer arrived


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
	if mine.is_empty():
		if rtts.size() >= samples or now - startMs >= timeoutMs:
			mine = NetDelay.choose(rtts, device, opts)
			_agree(now)
		else:
			tr.send(now, {"hs": "ping", "ts": now})
	if not mine.is_empty() and not done():
		tr.send(now, _hello())


## A handshake packet from the other peer (any packet with an "hs" field), at any time, during the match too.
func take(now: float, pk: Dictionary, tr: NetTransport) -> void:
	if heardAt < 0.0:
		heardAt = now
	match str(pk.get("hs", "")):
		"ping":
			tr.send(now, {"hs": "pong", "ts": pk.get("ts", 0.0)})
		"pong":
			# a ping sent before the other peer was there waited for it, not for the link: only later ones count
			if mine.is_empty() and float(pk.get("ts", -1.0)) >= heardAt:
				rtts.append(now - float(pk.get("ts", now)))
		"hello":
			if int(pk.get("v", -1)) != PROTO:
				failed = "protocol %s, this peer speaks %d" % [str(pk.get("v")), PROTO]
				return
			if str(pk.get("match", "")) != matchKey:
				failed = "the other peer is in another match (%s, this one %s)" % [str(pk.get("match")), matchKey]
				return
			var w = pk.get("world", {})
			theirWorld = w if w is Dictionary else {"g": "?"}   # not a world: fails as one that differs
			var why: String = "" if worldBlind else NetWorld.differs(world, theirWorld)
			if why != "":
				worldDiff = why
				failed = DIFFERENT_WORLDS
				tr.send(now, _hello())   # once: so the other PC sees the two worlds too, even if this one had sent no hello yet (it stops sending once failed)
				return
			var asked = pk.get("delay", -1)
			if not (asked is int or asked is float) or (capDelay and int(asked) > MAX_DELAY):
				failed = "the other PC asked for an input wait of %s ticks; at most %d" % [str(asked).left(24), MAX_DELAY]
				return
			theirs = int(asked)
			_agree(now)
			if done() and not bool(pk.get("got", false)):
				tr.send(now, _hello())


func _agree(now: float) -> void:
	if done() or mine.is_empty() or theirs < 0:
		return
	delay = maxi(int(mine.delay), theirs) if pickLarger else mini(int(mine.delay), theirs)
	doneAt = now


func _hello() -> Dictionary:
	var h := {"hs": "hello", "v": PROTO, "match": matchKey, "delay": int(mine.get("delay", 0)), "got": theirs >= 0}   # no proposal yet only when a refusal answers: a world that differs is refused before the delay is read
	if not world.is_empty():
		h["world"] = world
	return h


## The match key both peers must share: seed, AI flags, setup and the data hash. The hash (SimReplay.dataHash) covers
## the data files and the computer's level the match runs at, so call this after newMatch: a setup with no aiLevel runs
## at the level the process last held (DirAI.levelOf), and a peer left on another level is refused here.
static func keyOf(seed: int, ai: Dictionary, setup: Dictionary) -> String:
	var key: String = "%d|%s|%s" % [seed, JSON.stringify(ai, "", true), JSON.stringify(setup, "", true)]
	return key if keyPlain else key + "|" + SimReplay.dataHash(setup)
