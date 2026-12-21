class_name NetWebRtcTransport
extends NetTransport
## The game link over a WebRTC data channel (NetWebRtc), for online play: the same bytes as every transport (NetTransport.encode and
## decode). A packet from the other game is format-checked, and one that isn't the game's ends the link (Legal B5): too long, or one
## decode refuses. A link that has ended is closed, and NetLan says so as it does for any link ("lost" before the match, "gone" in it).

const MAX_PACKET: int = 65536   # far past the game's largest (a hello with its offer is a few kilobytes)

var rtc: NetWebRtc
var failed: String = ""


func _init(rtc_: NetWebRtc) -> void:
	rtc = rtc_


func send(_now: float, pk: Dictionary) -> void:
	if not isOpen():
		return
	var b := NetTransport.encode(pk)
	if rtc.ch.put_packet(b) == OK:
		pktOut += 1
		bytesOut += b.size()


func receive(_now: float) -> Array:
	var got: Array = []
	if failed != "" or rtc.ch == null:
		return got
	rtc.poll()
	while rtc.ch.get_available_packet_count() > 0:
		var b: PackedByteArray = rtc.ch.get_packet()
		var pk: Variant = NetTransport.decode(b) if b.size() <= MAX_PACKET else null
		if pk == null:
			failed = "a packet that isn't the game's"   # Legal B5: a bad packet ends the link (no part of it goes to the log)
			close()
			return []
		bytesIn += b.size()
		pktIn += 1
		got.append(pk)
	return got


func isOpen() -> bool:
	return failed == "" and rtc.connected()


func close() -> void:
	rtc.close()
