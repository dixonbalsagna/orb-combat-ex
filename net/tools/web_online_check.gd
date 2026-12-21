extends SceneTree
## Online play in a browser build, steps 1 and 2 (docs/net/web-online.md): the switch, and whether a browser takes the descriptions our codes
## rebuild. No network: nothing here opens a socket, and the page half never sets a local description on Orb's PC (that starts gathering).
##   godot --headless --path . --script res://net/tools/web_online_check.gd                                  the switch's rows
##   godot --headless --path . --script res://net/tools/web_online_check.gd -- --make=DIR [--negative-control] writes DIR/index.html: the
##       page, with the fixtures: offers and answers rebuilt from codes exactly as a joining or hosting game rebuilds them (NetOnlineCode.read,
##       then toSdp)
##   node tools/machine/capture.mjs eval --dir DIR --path "/index.html" --wait-js "typeof window.__web === 'string'" --js "window.__web" > FILE
##       the browser half, through Tools' launcher. "/index.html?local=1" also sets a local offer and our rebuilt answers on it: that gathers
##       (opens the browser's sockets), so CI's Linux runner only, never Orb's PC
##   godot --headless --path . --script res://net/tools/web_online_check.gd -- --read=FILE [--local] [--negative-control]
##       the verdict: every rebuilt offer taken (an answer made), every Chrome answer to them and Chrome's own offer read into a code that
##       keeps its fields, and with --local every rebuilt answer taken. Exit 0 only if all hold.
## The switch's rows: webOn is off as shipped; a web build (NetWebRtc.webBuild) can't play online with it off, can with it on, and never
## offers the home network (lan_available); a native build is as before.
## --negative-control: the rows, with the switch's default read as on, must fail one row; the page half, with one offer's fingerprint line
## dropped from the fixtures but still counted as good, must be caught as not taken. Exit 0 only when each control is caught.
## Addresses are the documentation ranges (203.0.113.0/24, 2001:db8::/32). Nothing here prints a description.

const FP: Array = [0x6B, 0x1D, 0x52, 0x0E, 0x93, 0xA4, 0x27, 0xC8, 0x5F, 0x31, 0xE6, 0x0A, 0xB7, 0x48, 0xD2, 0x19, 0x7C, 0x85, 0x2E, 0xF3, 0x64, 0x0B, 0xA9, 0x3D, 0xC1, 0x56, 0x78, 0xE2, 0x9F, 0x14, 0xAB, 0x40]
## Chrome's own candidate lines as it trickles them (no "a="), for its offer and answers: a public one each way, and the two it also makes that
## a code leaves out, an mDNS host name and a TCP one.
const CHROME_CANDS: Array = [
	"candidate:842163049 1 udp 1677729535 203.0.113.9 50123 typ srflx raddr 0.0.0.0 rport 0 generation 0 ufrag Ab12 network-cost 999",
	"candidate:1467250027 1 udp 2113937151 0b7e0c3a-2f1d-4c5e-9c8a-1a2b3c4d5e6f.local 54321 typ host generation 0 ufrag Ab12 network-cost 999",
	"candidate:3359216731 1 tcp 1518280447 203.0.113.9 9 typ host tcptype active generation 0 ufrag Ab12 network-cost 999",
	"candidate:2381927104 1 udp 1677729279 2001:db8::9 50124 typ srflx raddr :: rport 0 generation 0 ufrag Ab12 network-cost 999",
]
const CHROME_KEPT: String = "[[\"203.0.113.9\", 50123], [\"2001:db8:0:0:0:0:0:9\", 50124]]"

var failed: int = 0
var control: bool = false


func _init() -> void:
	var a: Dictionary = {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	control = a.has("negative-control")
	if a.has("make"):
		quit(_make(String(a.make)))
		return
	if a.has("read"):
		quit(_read(String(a.read), a.has("local")))
		return
	quit(_switch())


func _row(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failed += 1


## The switch: off as shipped, and what it does in a web build and a native one. The control reads the default as on.
func _switch() -> int:
	print("web online check: the switch")
	var shipped: bool = NetWebRtc.webOn
	if control:
		shipped = true
	_row(shipped == false, "NetWebRtc.webOn is off as shipped (no build's switches reach it: it is in code)")
	var link := NetLanLink.new(null)
	NetWebRtc.webBuild = 1
	NetWebRtc.webOn = false
	_row(not NetWebRtc.available() and not link.online_available(), "a web build with the switch off can't play online")
	_row(not link.lan_available(), "a web build never offers the home network")
	NetWebRtc.webOn = true
	_row(NetWebRtc.available() and link.online_available(), "a web build with the switch on can (the page's RTCPeerConnection)")
	NetWebRtc.webOn = false
	NetWebRtc.webBuild = 0
	_row(link.lan_available(), "a native build offers the home network")
	_row(NetWebRtc.available() == ClassDB.class_exists(&"WebRTCLibPeerConnection"), "a native build plays online as before: with the add-on (here %s)" % ClassDB.class_exists(&"WebRTCLibPeerConnection"))
	NetWebRtc.webBuild = -1
	return _verdict("WEB ONLINE SWITCH", control)


## A code's fields: kind, mid, setup, ICE text and candidates, with the fixed fingerprint.
static func _fields(kind: int, mid: String, setup: String, cands: Array, of: int = 0) -> Dictionary:
	return {"kind": kind, "mid": mid, "setup": setup, "ufrag": "Q7vT", "pwd": "kT4pZx9WqL2mN8rB3cD6fG1h", "fp": PackedByteArray(FP), "cands": cands, "of": of}


## A rebuilt description, as the game hands it to WebRTC: the code made, read back as a pasted code is, and rebuilt.
static func _rebuilt(f: Dictionary) -> Dictionary:
	var code: String = NetOnlineCode.encode(f)
	var r: Dictionary = NetOnlineCode.read(code, int(f.kind))
	return {"code": code, "sdp": NetOnlineCode.toSdp(r) if code != "" and String(r.get("why", "x")) == "" else ""}


func _make(dir: String) -> int:
	var v4: Array = ["203.0.113.7", 50000]
	var v4b: Array = ["203.0.113.8", 50002]
	var v6: Array = ["2001:db8:0:0:0:0:0:7", 50001]
	var v6b: Array = ["2001:db8:0:0:0:0:0:8", 50003]
	var offers: Array = [
		["offer_v4", _fields(NetOnlineCode.OFFER, "0", "actpass", [v4])],
		["offer_v4_v6", _fields(NetOnlineCode.OFFER, "0", "actpass", [v4, v6])],
		["offer_four", _fields(NetOnlineCode.OFFER, "0", "actpass", [v4, v4b, v6, v6b])],
		["offer_v6", _fields(NetOnlineCode.OFFER, "0", "actpass", [v6])],
		["offer_mid_data", _fields(NetOnlineCode.OFFER, "data", "actpass", [v4, v6])],
	]
	var answers: Array = [
		["answer_active", _fields(NetOnlineCode.REPLY, "0", "active", [v4, v6], 1234)],
		["answer_passive", _fields(NetOnlineCode.REPLY, "0", "passive", [v4], 1234)],
	]
	var fix: Dictionary = {"offers": [], "answers": [], "control": control}
	for o in offers:
		var b: Dictionary = _rebuilt(o[1])
		if String(b.sdp) == "":
			# a fixture whose code can't be made (four candidates over the length): the game drops the last ones until it fits, as fromSdp does
			var f: Dictionary = (o[1] as Dictionary).duplicate(true)
			while String(b.sdp) == "" and (f.cands as Array).size() > 1:
				(f.cands as Array).pop_back()
				b = _rebuilt(f)
		fix.offers.append({"name": o[0], "code": b.code, "sdp": b.sdp, "mid": String((o[1] as Dictionary).mid)})
	for o in answers:
		var b: Dictionary = _rebuilt(o[1])
		fix.answers.append({"name": o[0], "sdp": b.sdp})
	if control:   # one good offer loses its fingerprint line: a browser must refuse it, and the read must catch that
		var o: Dictionary = fix.offers[0]
		var keep: Array = []
		for l in String(o.sdp).split("\r\n"):
			if not l.begins_with("a=fingerprint:"):
				keep.append(l)
		o.sdp = "\r\n".join(keep)
		o.planted = true
	for o in fix.offers + fix.answers:
		if String(o.sdp) == "":
			print("  FAIL  fixture %s: its code couldn't be made" % o.name)
			return 1
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("index.html"), FileAccess.WRITE)
	if f == null:
		print("web online check: can't write %s" % dir)
		return 1
	f.store_string(PAGE.replace("__FIX__", JSON.stringify(fix)))
	f.close()
	print("web online check: wrote the page: %d offers, %d answers%s" % [fix.offers.size(), fix.answers.size(), ", one offer's fingerprint dropped (control)" if control else ""])
	return 0


func _read(path: String, local: bool) -> int:
	var txt: String = FileAccess.get_file_as_string(path).strip_edges()
	var j = JSON.parse_string(txt)
	if not (j is Dictionary):
		print("web online check: %s holds no page result" % path)
		return 1
	if j.has("fatal"):
		print("web online check: the page failed: %s" % String(j.fatal).left(200))
		return 1
	print("web online check: the browser's half (%s)" % String(j.get("ua", "?")))
	_row(String(j.get("rtc", "")) == "function", "the page has RTCPeerConnection")
	var planted: int = 0
	var caught: int = 0
	for o in j.get("offers", []):
		var took: bool = bool(o.get("ok", false))
		if bool(o.get("planted", false)):
			planted += 1
			caught += 0 if took else 1
		_row(took, "%s: the browser takes our rebuilt offer and answers it%s" % [o.name, "" if took else " (%s)" % String(o.get("err", "")).left(160)])
		if took:
			_chromeAnswer(o)
	var co: String = String(j.get("chromeOffer", ""))
	_row(co != "", "the browser made its own offer (a browser host's), with no local description set")
	if co != "":
		_chromeOffer(co)
	if local:
		_row((j.get("answers", []) as Array).size() == 2, "both rebuilt answers were tried (the page ran with ?local=1)")
		for o in j.get("answers", []):
			_row(bool(o.get("ok", false)), "%s: the browser takes our rebuilt answer to its offer%s" % [o.name, "" if bool(o.get("ok", false)) else " (%s)" % String(o.get("err", "")).left(160)])
	else:
		print("  --    the rebuilt answers: not tried here (setting the browser's own offer gathers; CI's Linux runner runs them with --local)")
	if control:
		print("negative control: the offer without its fingerprint was %s" % ("refused, and the check failed it" if caught == 1 and planted == 1 else "TAKEN, or not planted"))
		return 0 if planted == 1 and caught == 1 and failed > 0 else 1
	return _verdict("WEB ONLINE PAGE", false)


## Chrome's answer to one of our offers, read as a joining browser's reply code: its mid echoes ours, its DTLS role is a joiner's, and its ICE
## text and fingerprint survive the code.
func _chromeAnswer(o: Dictionary) -> void:
	var sdp: String = String(o.get("answer", ""))
	var m: Dictionary = NetOnlineCode.fromSdp(NetOnlineCode.REPLY, sdp, CHROME_CANDS, NetOnlineCode.tagOf(String(o.code)))
	var f: Dictionary = NetOnlineCode.read(String(m.get("code", "")), NetOnlineCode.REPLY) if String(m.get("why", "x")) == "" else {"why": String(m.get("why", ""))}
	var ok: bool = String(f.get("why", "x")) == "" and String(f.mid) == String(o.mid) and ["active", "passive"].has(String(f.setup)) \
		and _same(f, sdp) and str(f.cands) == CHROME_KEPT and int(f.of) == NetOnlineCode.tagOf(String(o.code))
	_row(ok, "%s: the browser's answer reads into a reply code that keeps its mid, its role (%s), its ICE text, its fingerprint and its two public candidates" % [o.name, String(f.get("setup", "?"))])


## Chrome's own offer (a browser hosting), read as a host code: mid 0, actpass, its ICE text and fingerprint kept, the mDNS and TCP candidates
## left out; and rebuilt, it is the same offer in our template.
func _chromeOffer(sdp: String) -> void:
	var m: Dictionary = NetOnlineCode.fromSdp(NetOnlineCode.OFFER, sdp, CHROME_CANDS)
	var f: Dictionary = NetOnlineCode.read(String(m.get("code", "")), NetOnlineCode.OFFER) if String(m.get("why", "x")) == "" else {"why": String(m.get("why", ""))}
	var ok: bool = String(f.get("why", "x")) == "" and String(f.setup) == "actpass" and _same(f, sdp) and str(f.cands) == CHROME_KEPT
	_row(ok, "the browser's offer reads into a host code (mid %s, %s), keeping its ICE text, its fingerprint and its two public candidates, %d letters" % [String(f.get("mid", "?")), String(f.get("setup", "?")), String(m.get("code", "")).length()])


## Whether a code's fields carry the description's own ICE text and fingerprint.
static func _same(f: Dictionary, sdp: String) -> bool:
	var uf: String = ""
	var pw: String = ""
	var fp: String = ""
	for l in sdp.split("\n"):
		var t: String = String(l).strip_edges()
		if t.begins_with("a=ice-ufrag:") and uf == "":
			uf = t.substr(12)
		elif t.begins_with("a=ice-pwd:") and pw == "":
			pw = t.substr(10)
		elif t.begins_with("a=fingerprint:sha-256 ") and fp == "":
			fp = t.substr(22).replace(":", "").to_upper()
	var hexes: String = ""
	for x in (f.fp as PackedByteArray):
		hexes += "%02X" % x
	return uf != "" and String(f.ufrag) == uf and String(f.pwd) == pw and hexes == fp


func _verdict(name: String, isControl: bool) -> int:
	if isControl:
		print("negative control: %s" % ("caught (%d row failed)" % failed if failed > 0 else "MISSED"))
		return 0 if failed > 0 else 1
	print("%s: %d check(s) failed" % [name, failed])
	return 0 if failed == 0 else 1


## The page: the fixtures, then each test in turn; window.__web gets the result. No local description is set unless ?local=1.
const PAGE: String = """<!doctype html><meta charset="utf-8"><title>web online check</title><body><script>
const FIX = __FIX__;
const CH = {negotiated: true, id: 1, ordered: false, maxRetransmits: 0};
(async () => {
  const out = {rtc: typeof RTCPeerConnection, ua: (navigator.userAgent.match(/(Headless)?Chrome\\/[0-9.]+/) || ['another browser'])[0], offers: [], answers: [], chromeOffer: ''};
  const local = new URLSearchParams(location.search).has('local');
  for (const o of FIX.offers) {
    const pc = new RTCPeerConnection({iceServers: []});
    const r = {name: o.name, code: o.code, mid: o.mid, planted: !!o.planted};
    try { await pc.setRemoteDescription({type: 'offer', sdp: o.sdp}); const a = await pc.createAnswer(); r.ok = true; r.answer = a.sdp; }
    catch (e) { r.ok = false; r.err = String((e && e.message) || e); }
    pc.close(); out.offers.push(r);
  }
  { const pc = new RTCPeerConnection({iceServers: []}); pc.createDataChannel('game', CH); const o = await pc.createOffer(); out.chromeOffer = o.sdp; pc.close(); }
  if (local) {
    for (const a of FIX.answers) {
      const pc = new RTCPeerConnection({iceServers: []}); pc.createDataChannel('game', CH);
      const r = {name: a.name};
      try { const o = await pc.createOffer(); await pc.setLocalDescription(o); await pc.setRemoteDescription({type: 'answer', sdp: a.sdp}); r.ok = true; }
      catch (e) { r.ok = false; r.err = String((e && e.message) || e); }
      pc.close(); out.answers.push(r);
    }
  }
  window.__web = JSON.stringify(out);
})().catch((e) => { window.__web = JSON.stringify({fatal: String(e)}); });
</script></body>
"""
