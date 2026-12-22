class_name NetOnline
extends RefCounted
## The code swap that starts an online match (docs/net/plans/online-webrtc.md sections 2 and 3). The host's game makes an offer code; the
## friend's game reads it (takeOffer) and makes a reply code; the host's game reads that (takeReply); the two games then connect straight to
## each other, and NetLan takes the link (transport) as it takes any. The WebRTC side (rtc) is NetWebRtc in the game, or a check's stand-in
## with the same calls; every code made or read here goes through NetOnlineCode, the same in both.
##
## state: idle (the joiner, before a paste), making (asking for this computer's internet address), code (this side's code is ready:
## the host waits for the reply's paste, the joiner for the connection), connecting (the host has the reply), open, failed.
## why, once failed: no_webrtc (this copy can't do it), no_internet (no internet address came), no_route (no direct connection).
## A paste that isn't taken leaves the state as it was and says why in pasteWhy: code_bad, code_kind, version, code_old (a reply made for
## an earlier code of this host). Codes are addresses (Legal B3): nothing here prints or logs one.

const MAKE_MS: float = 10000.0         # the most this side's addresses are waited on: the server's answer, and their hand-over
const CONNECT_MS: float = 30000.0      # the host: the most a direct connection is waited on once the reply is in
const REPLY_WAIT_MS: float = 300000.0  # the joiner: the most its reply waits for the host's paste and the connection

var role: int                 # NetOnlineCode.OFFER (the host) or REPLY (the joiner)
var rtc                       # the WebRTC side (NetWebRtc, or a check's stand-in); null: this copy has none
var state: String = "idle"
var why: String = ""
var code: String = ""         # this side's code, once made
var pasteWhy: String = ""     # why the last paste wasn't taken ("" when it was)
var _tag: int = -1            # the host: its own offer's; the joiner: the offer it answers
var _at: float = -1.0         # when this state began


func _init(role_: int, rtc_) -> void:
	role = role_
	rtc = rtc_


## The host: make the offer now.
func start(now: float) -> void:
	if role != NetOnlineCode.OFFER or state != "idle":
		return
	if rtc == null:
		_fail("no_webrtc")
		return
	rtc.begin(true, "")
	_enter("making", now)


## The joiner's paste of the host's code. False (pasteWhy) if it isn't taken.
func takeOffer(text, now: float) -> bool:
	pasteWhy = ""
	if role != NetOnlineCode.REPLY or state != "idle":
		return false
	var f: Dictionary = NetOnlineCode.read(text, NetOnlineCode.OFFER)
	if f.why != "":
		pasteWhy = String(f.why)
		return false
	if rtc == null:
		_fail("no_webrtc")
		return true
	_tag = NetOnlineCode.tagOf(String(text))
	rtc.begin(false, NetOnlineCode.toSdp(f))
	_enter("making", now)
	return true


## The host's paste of the friend's reply. False (pasteWhy) if it isn't taken; "code_old" when it answers an earlier code than this one.
func takeReply(text, now: float) -> bool:
	pasteWhy = ""
	if role != NetOnlineCode.OFFER or state != "code":
		return false
	var f: Dictionary = NetOnlineCode.read(text, NetOnlineCode.REPLY)
	if f.why != "":
		pasteWhy = String(f.why)
		return false
	if int(f.of) != _tag:
		pasteWhy = "code_old"
		return false
	rtc.answer(NetOnlineCode.toSdp(f))
	_enter("connecting", now)
	return true


func poll(now: float) -> void:
	if rtc == null or state == "idle" or state == "failed":
		return
	rtc.poll()
	if state == "open":
		return
	if state == "making":
		var l: Dictionary = rtc.local()
		if rtc.failed():
			_fail("no_webrtc")
		elif bool(l.done) or now - _at >= MAKE_MS:
			var m: Dictionary = NetOnlineCode.fromSdp(role, String(l.sdp), l.cands, _tag if role == NetOnlineCode.REPLY else 0)
			if m.why == "no_internet" and now - _at < MAKE_MS:
				return   # "complete" with no address a code can carry: one may still be on its way (net/webrtc.gd), so wait on
			if m.why != "":
				_fail("no_internet" if m.why == "no_internet" else "no_webrtc")
			else:
				code = String(m.code)
				if role == NetOnlineCode.OFFER:
					_tag = NetOnlineCode.tagOf(code)
				_enter("code", now)
		return
	if rtc.connected():
		_enter("open", now)
		return
	var wait: float = REPLY_WAIT_MS if state == "code" else CONNECT_MS
	if rtc.failed() or (state == "connecting" or role == NetOnlineCode.REPLY) and now - _at >= wait:
		_fail("no_route")


## The link, once open.
func transport() -> NetTransport:
	return rtc.transport() if state == "open" and rtc != null else null


func isOpen() -> bool:
	return state == "open"


func close() -> void:
	if rtc != null:
		rtc.close()


func _enter(s: String, now: float) -> void:
	state = s
	_at = now


func _fail(w: String) -> void:
	state = "failed"
	why = w
	if rtc != null:
		rtc.close()
