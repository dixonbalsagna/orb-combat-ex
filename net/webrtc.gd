class_name NetWebRtc
extends RefCounted
## The WebRTC side of online play (docs/net/plans/online-webrtc.md section 1): one peer connection and one data channel, through Godot's
## own WebRTCPeerConnection, which the webrtc-native add-on provides in a native build (Tools fetches it: docs/tools/pending/webrtc-fetch).
## NetOnline drives it through the calls below, as it drives a check's stand-in; nothing else here knows about codes.
##   begin(offer, remote)   the host's offer (offer true), or the joiner's answer to the host's offer (remote: its rebuilt description)
##   answer(remote)         the host takes the joiner's answer (its rebuilt description)
##   poll()                 every frame
##   local()                {sdp, cands, done}: this side's description, the candidate lines gathered so far, and whether gathering is done
##   connected(), failed()  the data channel is open; the connection has failed or closed
##   transport()            the NetTransport over the channel, once connected
##   close()                ends the link and lets the connection go (the add-on's exit waits on any still alive: see close())
## The channel is negotiated (id 1), unordered and never resent (net/transport.gd: the protocol above resends what wasn't acknowledged).
## Only Cloudflare's address server is asked, and only once Online is chosen (Legal B1 and B2). Nothing here prints: a description holds
## addresses (Legal B3).

const STUN: String = "stun:stun.cloudflare.com:3478"
const CHANNEL: Dictionary = {"negotiated": true, "id": 1, "ordered": false, "maxRetransmits": 0}
## How long gathering must have read complete before this side's addresses are taken as all there. The add-on's library says "complete"
## while addresses it has just found are still on their way to us (a queue on its own threads, slowest at a process's first connect:
## CI met it twice, 2026-12-22). This covers a list part arrived; with no address at all, NetOnline waits on instead (MAKE_MS).
const SETTLE_MS: int = 250

## The address servers asked. A CI check's only, which runs two peers on the runner's own address and asks no one ([]); the game never sets it.
static var servers: Array = [STUN]
static var _available: int = -1   # whether this build can make a peer connection: -1 not asked yet
static var webBuild: int = -1   # tests only: 1 acts as a web build, 0 as a native one; -1 the build's own (OS.has_feature("web"))

var pc: WebRTCPeerConnection = null
var ch: WebRTCDataChannel = null
var _sdp: String = ""
var _cands: Array = []
var _failed: bool = false
var atComplete: int = -1     # the addresses that had arrived when gathering first read complete (-1: it never did); webrtc_check reads it
var lateMs: int = 0          # and the longest one took to arrive after that; webrtc_check reads it
var _completeAt: int = -1    # when gathering first read complete (ms), -1 not yet
var _tr: WeakRef = null   # the transport, once made: weak, as the transport holds this link (a strong pair is never freed)


## Whether this copy can play online. A native build: the add-on's peer connection is registered (Tools' load check reads the same class).
## Nothing is made to find out: without the add-on, Godot's own WebRTCPeerConnection is a stand-in whose calls only warn. A browser build:
## never. There is no browser version for players (ADR 0016); the internal web build is a test tool (docs/net/web-online.md).
static func available() -> bool:
	if isWeb():
		return false
	if _available < 0:
		_available = 1 if ClassDB.class_exists(&"WebRTCLibPeerConnection") else 0
	return _available == 1


## A browser build (or a check acting as one: webBuild).
static func isWeb() -> bool:
	return webBuild == 1 if webBuild >= 0 else OS.has_feature("web")


func begin(offer: bool, remote: String) -> void:
	atComplete = -1
	lateMs = 0
	_completeAt = -1
	pc = WebRTCPeerConnection.new()
	var ice: Array = []
	for s in servers:
		ice.append({"urls": [String(s)]})
	if pc.initialize({"iceServers": ice}) != OK:
		_failed = true
		return
	ch = pc.create_data_channel("game", CHANNEL)
	if ch == null:
		_failed = true
		return
	pc.session_description_created.connect(_described)
	pc.ice_candidate_created.connect(_candidate)   # a method, not a lambda: a lambda holds this object, which holds pc (never freed)
	var e: int = pc.create_offer() if offer else pc.set_remote_description("offer", remote)   # an offer set as remote makes the answer
	if e != OK:
		_failed = true


func _candidate(_media: String, _index: int, name: String) -> void:
	_cands.append(name)
	if _completeAt >= 0:
		lateMs = maxi(lateMs, Time.get_ticks_msec() - _completeAt)


func _described(type: String, sdp: String) -> void:
	_sdp = sdp
	if pc.set_local_description(type, sdp) != OK:
		_failed = true


func answer(remote: String) -> void:
	if pc == null or pc.set_remote_description("answer", remote) != OK:
		_failed = true


func poll() -> void:
	if pc != null and not _failed:
		pc.poll()


func local() -> Dictionary:
	var done: bool = false
	if pc != null and _sdp != "" and pc.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE:
		var t: int = Time.get_ticks_msec()
		if _completeAt < 0:
			_completeAt = t
			atComplete = _cands.size()
		done = t - _completeAt >= SETTLE_MS   # NetOnline polls between these readings, which hands over what was still on its way
	return {"sdp": _sdp, "cands": _cands.duplicate(), "done": done}


func connected() -> bool:
	return not _failed and ch != null and ch.get_ready_state() == WebRTCDataChannel.STATE_OPEN


func failed() -> bool:
	if _failed or pc == null:
		return _failed
	var s: int = pc.get_connection_state()
	return s == WebRTCPeerConnection.STATE_FAILED or s == WebRTCPeerConnection.STATE_CLOSED


func transport() -> NetTransport:
	var t: NetTransport = _tr.get_ref() if _tr != null else null
	if t == null and connected():
		t = NetWebRtcTransport.new(self)
		_tr = weakref(t)
	return t


## Ends the link and lets go of the connection. The add-on frees a peer connection only with its object, and a native game's exit waits
## on every one still alive (webrtc-native's rtc::Cleanup().wait()): CI's two-game check ran clean, then never quit. So nothing here
## keeps one past close(), and nothing holds this object in a loop with its connection (the candidate method, the weak transport).
func close() -> void:
	if ch != null:
		ch.close()
	if pc != null:
		pc.close()
	ch = null
	pc = null
	_tr = null
	_failed = true
